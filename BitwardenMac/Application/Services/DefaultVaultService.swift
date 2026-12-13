import BitwardenSdk
import Foundation

/// The default `VaultService` implementation, which delegates all cryptographic operations to the
/// Bitwarden SDK and persists only SDK-encrypted output.
final class DefaultVaultService: VaultService {
    /// A syntactically valid placeholder for the encrypted account private key. The local vault
    /// performs only symmetric cryptography, for which the user key alone is sufficient; the SDK
    /// logs a warning and continues when this placeholder cannot be unwrapped.
    private static let placeholderPrivateKey = "2.AAAAAAAAAAAAAAAAAAAAAA==|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="

    /// The store which keeps the vault's secrets in the keychain.
    private let userKeyStore: UserKeyStore

    /// The store which persists SDK-encrypted ciphers.
    private let cipherStore: CipherStore

    /// The client used to make Bitwarden API and identity requests.
    private let apiClient: APIClient

    /// The store which persists the signed-in account's session.
    private let sessionStore: SessionStore

    /// The SDK client, present only while the vault is unlocked.
    private var client: Client?

    var isVaultCreated: Bool {
        userKeyStore.hasMasterPassword
    }

    var email: String {
        sessionStore.session?.email
            ?? userKeyStore.email
            ?? String(localized: "local@bitwarden.local", comment: "Fallback email for the local vault.")
    }

    var isSignedIn: Bool {
        sessionStore.session != nil
    }

    var accountEmail: String? {
        sessionStore.session?.email
    }

    /// Initializes the service with the provided stores.
    ///
    /// - Parameters:
    ///   - userKeyStore: The store which keeps the vault's secrets in the keychain.
    ///   - cipherStore: The store which persists SDK-encrypted ciphers.
    ///   - apiClient: The client used to make Bitwarden API and identity requests.
    ///   - sessionStore: The store which persists the signed-in account's session.
    init(
        userKeyStore: UserKeyStore = DefaultUserKeyStore(),
        cipherStore: CipherStore = DefaultCipherStore(),
        apiClient: APIClient? = nil,
        sessionStore: SessionStore = DefaultSessionStore(),
    ) {
        self.userKeyStore = userKeyStore
        self.cipherStore = cipherStore
        self.apiClient = apiClient ?? DefaultAPIClient(sessionStore: sessionStore)
        self.sessionStore = sessionStore
    }

    func createVault(email: String, password: String) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }
        try userKeyStore.createVault(email: email, password: password)
        try await initializeCrypto(password: password)
    }

    func unlock(password: String) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }
        if let session = sessionStore.session {
            try await initializeCrypto(password: password, session: session)
        } else {
            try await initializeCrypto(password: password)
        }
    }

    func lock() async {
        client = nil
    }

    func items() async throws -> [VaultItem] {
        let client = try requireClient()
        var items: [VaultItem] = []
        for stored in try cipherStore.read() {
            let cipherView = try await client.vault().ciphers().decrypt(cipher: stored.cipher)
            items.append(VaultItem(cipherView: cipherView))
        }
        return items
    }

    func save(_ item: VaultItem) async throws {
        let client = try requireClient()
        var cipherView = item.cipherView
        // cipherView.revisionDate = Date()
        let context = try await client.vault().ciphers().encrypt(cipherView: cipherView)
        try upsert(StoredCipher(cipher: context.cipher))
    }

    func delete(id: String) async throws {
        try requireClient()
        try update(id: id) { cipher in
            cipher.deletedDate = Date()
            cipher.revisionDate = Date()
        }
    }

    func restore(id: String) async throws {
        try requireClient()
        try update(id: id) { cipher in
            cipher.deletedDate = nil
            cipher.revisionDate = Date()
        }
    }

    func deletePermanently(id: String) async throws {
        try requireClient()
        try writeCiphers(cipherStore.read().filter { $0.id != id })
    }

    func emptyTrash() async throws {
        try requireClient()
        try writeCiphers(cipherStore.read().filter { $0.deletedDate == nil })
    }

    var isBiometricUnlockAvailable: Bool {
        userKeyStore.isBiometricUnlockAvailable && isVaultCreated
    }

    var isBiometricUnlockEnabled: Bool {
        userKeyStore.isBiometricUnlockEnabled
    }

    func enableBiometricUnlock(password: String) async throws {
        guard isVaultCreated else { throw VaultServiceError.vaultLocked }
        try await userKeyStore.enableBiometricUnlock(password: password)
    }

    func disableBiometricUnlock() throws {
        try userKeyStore.disableBiometricUnlock()
    }

    func unlockWithBiometrics() async throws {
        let userKey = try await userKeyStore.biometricUserKey()
        try await initializeCrypto(userKey: userKey)
    }

    func signIn(email: String, password: String) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }

        // Complete the pre-login and hash the master password for the server, mirroring the iOS
        // app's `AuthService.loginWithMasterPassword`.
        let prelogin = try await performAPI {
            try await self.apiClient.preLogin(email: email)
        }
        let authClient = Self.makeClient()
        let passwordHash = try await authClient.auth().hashPassword(
            email: email,
            password: password,
            kdfParams: prelogin.sdkKdf,
            purpose: .serverAuthorization,
        )
        let token = try await performAPI {
            try await self.apiClient.login(email: email, passwordHash: passwordHash)
        }

        guard let userKey = token.key else {
            throw VaultServiceError.serverError(String(
                localized: "The account response did not include the vault keys.",
                comment: "Message for a login response missing the user key.",
            ))
        }
        let privateKey = token.privateKey ?? Self.placeholderPrivateKey

        // Initialize the SDK's user crypto, which derives the master key from the password and
        // unwraps the user key from the login response. An incorrect server password throws here
        // as well. This mirrors the iOS app's `AuthRepository.unlockVaultWithPassword`.
        let client = Self.makeClient()
        do {
            try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
                userId: nil,
                kdfParams: token.sdkKdf,
                email: email,
                accountCryptographicState: .v1(privateKey: privateKey),
                method: .masterPasswordUnlock(
                    password: password,
                    masterPasswordUnlock: MasterPasswordUnlockData(
                        kdf: token.sdkKdf,
                        masterKeyWrappedUserKey: userKey,
                        salt: email,
                    ),
                ),
                upgradeToken: nil,
            ))
        } catch {
            throw VaultServiceError.incorrectPassword
        }

        try sessionStore.save(Session(
            email: email,
            accessToken: token.accessToken,
            refreshToken: token.refreshToken,
            expiresAt: Date().addingTimeInterval(TimeInterval(token.expiresIn)),
            kdf: token.kdf,
            kdfIterations: token.kdfIterations,
            kdfMemory: token.kdfMemory,
            kdfParallelism: token.kdfParallelism,
            masterKeyWrappedUserKey: userKey,
            salt: email,
            privateKey: privateKey,
        ))
        self.client = client

        try await sync()
    }

    func signOut() async throws {
        guard sessionStore.session != nil else { return }
        client = nil
        try sessionStore.clear()
        try cipherStore.write([])
    }

    func sync() async throws {
        _ = try requireClient()
        guard sessionStore.session != nil else { throw VaultServiceError.vaultLocked }
        let response = try await performAPI {
            try await self.apiClient.sync()
        }

        // Server ciphers replace stored ciphers with the same id; local-only ciphers are kept
        // until cipher changes are pushed to the server.
        let serverCiphers = response.ciphers.map(StoredCipher.init(responseModel:))
        let merged = Self.merging(server: serverCiphers, into: try cipherStore.read())
        try cipherStore.write(merged)
    }

    /// Merges the server's ciphers into the stored ciphers, replacing any stored cipher with the
    /// same identifier.
    ///
    /// - Parameters:
    ///   - server: The ciphers from the server's sync response.
    ///   - stored: The locally stored ciphers.
    /// - Returns: The merged list of ciphers.
    ///
    static func merging(server: [StoredCipher], into stored: [StoredCipher]) -> [StoredCipher] {
        var merged = stored
        for serverCipher in server {
            guard let id = serverCipher.id else { continue }
            if let index = merged.firstIndex(where: { $0.id == id }) {
                merged[index] = serverCipher
            } else {
                merged.append(serverCipher)
            }
        }
        return merged
    }

    /// Maps API and network errors to vault service errors.
    private func performAPI<T>(_ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch let error as IdentityTokenRequestError {
            switch error {
            case .twoFactorRequired, .twoFactorProvidersNotConfigured:
                throw VaultServiceError.twoFactorRequired
            default:
                throw VaultServiceError.invalidCredentials
            }
        } catch let error as ServerError {
            throw VaultServiceError.serverError(error.message)
        } catch is URLError {
            throw VaultServiceError.networkUnavailable
        }
    }

    /// Initializes the SDK client's user crypto with the provided user key.
    private func initializeCrypto(userKey: String) async throws {
        let client = Self.makeClient()
        try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
            userId: nil,
            kdfParams: .pbkdf2(iterations: 600_000),
            email: email,
            accountCryptographicState: .v1(privateKey: Self.placeholderPrivateKey),
            method: .decryptedKey(decryptedUserKey: userKey),
            upgradeToken: nil,
        ))
        self.client = client
    }

    /// Initializes the SDK client's user crypto with the user key matching the provided password.
    private func initializeCrypto(password: String) async throws {
        try await initializeCrypto(userKey: userKeyStore.userKey(password: password))
    }

    /// Initializes the SDK client's user crypto for a signed-in account by unwrapping the
    /// session's stored user key with the provided password.
    private func initializeCrypto(password: String, session: Session) async throws {
        let client = Self.makeClient()
        do {
            try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
                userId: nil,
                kdfParams: session.sdkKdf,
                email: session.email,
                accountCryptographicState: .v1(privateKey: session.privateKey),
                method: .masterPasswordUnlock(
                    password: password,
                    masterPasswordUnlock: MasterPasswordUnlockData(
                        kdf: session.sdkKdf,
                        masterKeyWrappedUserKey: session.masterKeyWrappedUserKey,
                        salt: session.salt,
                    ),
                ),
                upgradeToken: nil,
            ))
        } catch {
            throw VaultServiceError.incorrectPassword
        }
        self.client = client
    }

    /// Creates an SDK client for the app's local cryptographic operations.
    private static func makeClient() -> Client {
        Client(
            tokenProvider: NoOpManagedTokens(),
            settings: Self.clientSettings,
            managedSettings: ManagedSettingsBindingClient(),
        )
    }

    /// The settings used to create SDK clients.
    private static var clientSettings: ClientSettings {
        ClientSettings(
            identityUrl: "https://identity.bitwarden.com",
            apiUrl: "https://api.bitwarden.com",
            userAgent: "Bitwarden Mac",
            deviceType: .macOsDesktop,
            deviceIdentifier: nil,
            bitwardenClientVersion: nil,
            bitwardenPackageType: nil,
        )
    }

    /// Returns the SDK client, throwing if the vault is locked.
    private func requireClient() throws -> Client {
        guard let client else { throw VaultServiceError.vaultLocked }
        return client
    }

    /// Inserts the provided cipher into the store, replacing any existing cipher with the same id.
    private func upsert(_ cipher: StoredCipher) throws {
        var ciphers = try cipherStore.read()
        if let index = ciphers.firstIndex(where: { $0.id == cipher.id }) {
            ciphers[index] = cipher
        } else {
            ciphers.append(cipher)
        }
        try cipherStore.write(ciphers)
    }

    /// Applies the provided mutation to the stored cipher with the given id and persists the
    /// result.
    private func update(id: String, mutate: (inout StoredCipher) -> Void) throws {
        var ciphers = try cipherStore.read()
        guard let index = ciphers.firstIndex(where: { $0.id == id }) else { return }
        mutate(&ciphers[index])
        try writeCiphers(ciphers)
    }

    /// Persists the provided ciphers.
    private func writeCiphers(_ ciphers: [StoredCipher]) throws {
        try cipherStore.write(ciphers)
    }
}

/// A `ClientManagedTokens` which reports no SDK-managed access token; the app supplies tokens to
/// the server through its own API client and uses the SDK for local cryptography only.
private final class NoOpManagedTokens: ClientManagedTokens {
    func getAccessToken() async -> String? {
        nil
    }
}
