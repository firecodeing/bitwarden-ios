import BitwardenKitMac
import BitwardenSdk
import Foundation

/// The default `VaultService` implementation, which delegates all cryptographic operations to the
/// Bitwarden SDK and persists only SDK-encrypted output.
final class DefaultVaultService: VaultService {
    /// A syntactically valid placeholder for the encrypted account private key. The vault
    /// performs only symmetric cryptography for the user key alone; the SDK logs a warning and
    /// continues when this placeholder cannot be unwrapped.
    private static let placeholderPrivateKey = "2.AAAAAAAAAAAAAAAAAAAAAA==|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="

    /// The identifier the SDK requires in order to initialize per-user cryptographic state for
    /// the app's single account.
    private static let localUserId = "00000000-0000-0000-0000-000000000001"

    /// The store which manages the biometric-protected user key in the keychain.
    private let userKeyStore: UserKeyStore

    /// The store which persists SDK-encrypted ciphers.
    private let cipherStore: CipherStore

    /// The store which persists SDK-encrypted folders.
    private let folderStore: FolderStore

    /// The client used to make Bitwarden API and identity requests.
    private var apiClient: APIClient

    /// The service which manages the app's environment URLs.
    private let environmentService: EnvironmentService

    /// The service which persists the environment URLs.
    private let environmentStateService: DefaultEnvironmentStateService

    /// Whether an API client was injected at initialization, in which case the environment's
    /// URLs are not applied to it.
    private let isAPIClientInjected: Bool

    /// The store which persists the signed-in account's session.
    private let sessionStore: SessionStore

    /// The SDK client, present only while the vault is unlocked.
    private var client: Client?

    var isSignedIn: Bool {
        sessionStore.session != nil
    }

    var accountEmail: String? {
        sessionStore.session?.email
    }

    var serverHost: String {
        let urls = environmentStateService.storedEnvironmentURLs ?? .defaultUS
        let baseURL = urls.webVault ?? urls.base
        return baseURL?.host ?? "vault.bitwarden.com"
    }

    /// Initializes the service with the provided stores.
    ///
    /// - Parameters:
    ///   - userKeyStore: The store which manages the biometric-protected user key in the
    ///     keychain.
    ///   - cipherStore: The store which persists SDK-encrypted ciphers.
    ///   - folderStore: The store which persists SDK-encrypted folders.
    ///   - apiClient: The client used to make Bitwarden API and identity requests.
    ///   - sessionStore: The store which persists the signed-in account's session.
    ///   - environmentStateService: The service which persists the environment URLs.
    ///   - errorReporter: The service which reports non-fatal errors.
    init(
        userKeyStore: UserKeyStore = DefaultUserKeyStore(),
        cipherStore: CipherStore = DefaultCipherStore(),
        folderStore: FolderStore = DefaultFolderStore(),
        apiClient: APIClient? = nil,
        sessionStore: SessionStore = DefaultSessionStore(),
        environmentStateService: DefaultEnvironmentStateService = DefaultEnvironmentStateService(),
        errorReporter: ErrorReporter = OSLogErrorReporter(),
    ) {
        self.userKeyStore = userKeyStore
        self.cipherStore = cipherStore
        self.folderStore = folderStore
        self.sessionStore = sessionStore
        self.environmentStateService = environmentStateService
        self.environmentService = DefaultEnvironmentService(
            environmentStateService: environmentStateService,
            errorReporter: errorReporter,
        )
        self.isAPIClientInjected = apiClient != nil
        let urls = EnvironmentURLs(
            environmentURLData: environmentStateService.storedEnvironmentURLs ?? .defaultUS,
        )
        self.apiClient = apiClient ?? DefaultAPIClient(
            apiUrl: urls.apiURL,
            identityUrl: urls.identityURL,
            sessionStore: sessionStore,
        )
    }

    func unlock(password: String) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }
        guard let session = sessionStore.session else { throw VaultServiceError.vaultLocked }
        try await initializeCrypto(password: password, session: session)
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
        try writeCiphers(cipherStore.read().filter { !idsMatch($0.id, id) })
    }

    func emptyTrash() async throws {
        try requireClient()
        try writeCiphers(cipherStore.read().filter { $0.deletedDate == nil })
    }

    var isBiometricUnlockAvailable: Bool {
        userKeyStore.isBiometricUnlockAvailable && isSignedIn
    }

    var isBiometricUnlockEnabled: Bool {
        userKeyStore.isBiometricUnlockEnabled
    }

    func enableBiometricUnlock(password: String) async throws {
        guard let session = sessionStore.session else { throw VaultServiceError.vaultLocked }
        let client = try await initializeCrypto(password: password, session: session)
        let userKey = try await client.crypto().getUserEncryptionKey()
        try await userKeyStore.storeBiometricKey(userKey)
    }

    func disableBiometricUnlock() throws {
        try userKeyStore.disableBiometricUnlock()
    }

    func unlockWithBiometrics() async throws {
        guard let session = sessionStore.session else { throw VaultServiceError.vaultLocked }
        let userKey = try await userKeyStore.biometricUserKey()
        try await initializeCrypto(userKey: userKey, email: session.email)
    }

    func signIn(email: String, password: String, serverURL: URL?) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }

        if let serverURL {
            // Set the environment URLs before authenticating, mirroring the iOS app's flow of
            // saving the environment prior to login.
            await environmentService.setPreAuthURLs(urls: EnvironmentURLData(base: serverURL))
            rebuildAPIClient()
        }

        // Complete the pre-login and hash the master password for the server, mirroring the iOS
        // app's `AuthService.loginWithMasterPassword`.
        let prelogin = try await performAPI {
            try await self.apiClient.preLogin(email: email)
        }
        let authClient = makeClient()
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
        let client = makeClient()
        do {
            try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
                userId: Self.localUserId,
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
        try userKeyStore.removeAll()
        try cipherStore.write([])
        try folderStore.write([])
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

        // Server folders replace stored folders with the same id; local-only folders are kept
        // until folder changes are pushed to the server.
        let serverFolders = response.folders.map(StoredFolder.init(responseModel:))
        let mergedFolders = Self.merging(folders: serverFolders, into: try folderStore.read())
        try folderStore.write(mergedFolders)
    }

    func folders() async throws -> [VaultFolder] {
        let client = try requireClient()
        return try folderStore.read().map { stored in
            let view = try client.vault().folders().decrypt(folder: Folder(
                id: Self.sdkFolderId(stored.id),
                name: stored.name ?? "",
                revisionDate: stored.revisionDate,
            ))
            return VaultFolder(
                id: stored.id ?? UUID().uuidString,
                name: view.name,
                revisionDate: stored.revisionDate,
            )
        }
    }

    @discardableResult
    func createFolder(named name: String) async throws -> String {
        let client = try requireClient()
        let folder = try client.vault().folders().encrypt(folder: FolderView(id: nil, name: name, revisionDate: Date()))
        var stored: StoredFolder
        if isSignedIn {
            let response = try await performAPI {
                try await self.apiClient.createFolder(FolderRequestModel(name: folder.name))
            }
            stored = StoredFolder(responseModel: response)
        } else {
            stored = StoredFolder(id: UUID().uuidString, name: folder.name, revisionDate: folder.revisionDate)
        }
        try upsertFolder(stored)
        guard let id = stored.id else { throw VaultServiceError.serverError(String(
            localized: "The folder response did not include an identifier.",
            comment: "Message for a folder response missing its identifier.",
        )) }
        return id
    }

    func renameFolder(id: String, to name: String) async throws {
        let client = try requireClient()
        guard let stored = try folderStore.read().first(where: { $0.id == id }) else { return }
        let folder = try client.vault().folders().encrypt(folder: FolderView(
            id: Self.sdkFolderId(id),
            name: name,
            revisionDate: stored.revisionDate,
        ))
        var updated: StoredFolder
        if isSignedIn {
            let response = try await performAPI {
                try await self.apiClient.updateFolder(id: id, folder: FolderRequestModel(name: folder.name))
            }
            updated = StoredFolder(responseModel: response)
        } else {
            updated = StoredFolder(id: id, name: folder.name, revisionDate: Date())
        }
        try upsertFolder(updated)
    }

    func deleteFolder(id: String) async throws {
        try requireClient()
        if isSignedIn {
            try await performAPI {
                try await self.apiClient.deleteFolder(id: id)
            }
        }
        try folderStore.write(try folderStore.read().filter { $0.id != id })

        // Moving items out of the deleted folder mirrors the server, which clears the folder
        // assignment of any cipher contained in a deleted folder.
        var ciphers = try cipherStore.read()
        var changed = false
        for index in ciphers.indices where ciphers[index].folderId == id {
            ciphers[index].folderId = nil
            changed = true
        }
        if changed {
            try cipherStore.write(ciphers)
        }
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

    /// Merges the server's folders into the stored folders, replacing any stored folder with the
    /// same identifier.
    ///
    /// - Parameters:
    ///   - folders: The folders from the server's sync response.
    ///   - stored: The locally stored folders.
    /// - Returns: The merged list of folders.
    ///
    static func merging(folders: [StoredFolder], into stored: [StoredFolder]) -> [StoredFolder] {
        var merged = stored
        for serverFolder in folders {
            guard let id = serverFolder.id else { continue }
            if let index = merged.firstIndex(where: { $0.id == id }) {
                merged[index] = serverFolder
            } else {
                merged.append(serverFolder)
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

    /// Initializes the SDK client's user crypto with the provided decrypted user key.
    private func initializeCrypto(userKey: String, email: String) async throws {
        let client = makeClient()
        try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
            userId: Self.localUserId,
            kdfParams: .pbkdf2(iterations: 600_000),
            email: email,
            accountCryptographicState: .v1(privateKey: Self.placeholderPrivateKey),
            method: .decryptedKey(decryptedUserKey: userKey),
            upgradeToken: nil,
        ))
        self.client = client
    }

    /// Initializes the SDK client's user crypto for a signed-in account by unwrapping the
    /// session's stored user key with the provided password.
    @discardableResult
    private func initializeCrypto(password: String, session: Session) async throws -> Client {
        let client = makeClient()
        do {
            try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
                userId: Self.localUserId,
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
        return client
    }

    /// Creates an SDK client for the app's cryptographic operations.
    private func makeClient() -> Client {
        Client(
            tokenProvider: NoOpManagedTokens(),
            settings: Self.clientSettings(
                apiUrl: environmentService.apiURL,
                identityUrl: environmentService.identityURL,
            ),
            managedSettings: ManagedSettingsBindingClient(),
        )
    }

    /// The settings used to create SDK clients.
    ///
    /// - Parameters:
    ///   - apiUrl: The base URL of the Bitwarden API.
    ///   - identityUrl: The base URL of the Bitwarden identity service.
    ///
    /// - Returns: The settings for the SDK client.
    private static func clientSettings(apiUrl: URL, identityUrl: URL) -> ClientSettings {
        ClientSettings(
            identityUrl: identityUrl.absoluteString,
            apiUrl: apiUrl.absoluteString,
            userAgent: "Bitwarden Mac",
            deviceType: .macOsDesktop,
            deviceIdentifier: nil,
            bitwardenClientVersion: nil,
            bitwardenPackageType: nil,
        )
    }

    /// Rebuilds the API client with the environment's current URLs. The client is not rebuilt
    /// when an API client was injected at initialization.
    private func rebuildAPIClient() {
        guard !isAPIClientInjected else { return }
        apiClient = DefaultAPIClient(
            apiUrl: environmentService.apiURL,
            identityUrl: environmentService.identityURL,
            sessionStore: sessionStore,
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
        if let index = ciphers.firstIndex(where: { idsMatch($0.id, cipher.id) }) {
            ciphers[index] = cipher
        } else {
            ciphers.append(cipher)
        }
        try cipherStore.write(ciphers)
    }

    /// Converts a folder identifier to the SDK's UUID-based identifier type, or `nil` when the
    /// identifier is not a UUID, such as for locally generated folders. The SDK requires only
    /// the name for folder encryption and decryption.
    private static func sdkFolderId(_ id: String?) -> FolderId? {
        id.flatMap(UUID.init(uuidString:)).map(\.uuidString)
    }

    /// Inserts the provided folder into the store, replacing any existing folder with the same id.
    private func upsertFolder(_ folder: StoredFolder) throws {
        var folders = try folderStore.read()
        if let id = folder.id, let index = folders.firstIndex(where: { $0.id == id }) {
            folders[index] = folder
        } else {
            folders.append(folder)
        }
        try folderStore.write(folders)
    }

    /// Applies the provided mutation to the stored cipher with the given id and persists the
    /// result.
    private func update(id: String, mutate: (inout StoredCipher) -> Void) throws {
        var ciphers = try cipherStore.read()
        guard let index = ciphers.firstIndex(where: { idsMatch($0.id, id) }) else { return }
        mutate(&ciphers[index])
        try writeCiphers(ciphers)
    }

    /// Persists the provided ciphers.
    private func writeCiphers(_ ciphers: [StoredCipher]) throws {
        try cipherStore.write(ciphers)
    }

    /// Compares two cipher identifiers for equality, ignoring case: the SDK normalizes UUIDs to
    /// lowercase when they cross the FFI boundary, while ids generated by the app or provided by
    /// the server may use any casing.
    private func idsMatch(_ lhs: String?, _ rhs: String?) -> Bool {
        switch (lhs, rhs) {
        case let (lhs?, rhs?): lhs.caseInsensitiveCompare(rhs) == .orderedSame
        case (nil, nil): true
        default: false
        }
    }
}

/// A `ClientManagedTokens` which reports no SDK-managed access token; the app supplies tokens to
/// the server through its own API client and uses the SDK for local cryptography only.
private final class NoOpManagedTokens: ClientManagedTokens {
    func getAccessToken() async -> String? {
        nil
    }
}
