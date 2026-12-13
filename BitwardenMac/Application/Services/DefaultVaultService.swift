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

    /// The SDK client, present only while the vault is unlocked.
    private var client: Client?

    var isVaultCreated: Bool {
        userKeyStore.hasMasterPassword
    }

    var email: String {
        userKeyStore.email ?? String(localized: "local@bitwarden.local", comment: "Fallback email for the local vault.")
    }

    /// Initializes the service with the provided stores.
    ///
    /// - Parameters:
    ///   - userKeyStore: The store which keeps the vault's secrets in the keychain.
    ///   - cipherStore: The store which persists SDK-encrypted ciphers.
    init(userKeyStore: UserKeyStore = DefaultUserKeyStore(), cipherStore: CipherStore = DefaultCipherStore()) {
        self.userKeyStore = userKeyStore
        self.cipherStore = cipherStore
    }

    func createVault(email: String, password: String) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }
        try userKeyStore.createVault(email: email, password: password)
        try await initializeCrypto(password: password)
    }

    func unlock(password: String) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }
        try await initializeCrypto(password: password)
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

    /// Initializes the SDK client's user crypto with the provided user key.
    private func initializeCrypto(userKey: String) async throws {
        let client = Client(settings: ClientSettings(
            identityUrl: "https://identity.bitwarden.com",
            apiUrl: "https://api.bitwarden.com",
            userAgent: "Bitwarden Mac",
            deviceType: .macOsDesktop,
            deviceIdentifier: nil,
            bitwardenClientVersion: nil,
            bitwardenPackageType: nil,
        ))
        try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
            kdfParams: .pbkdf2(iterations: 600_000),
            email: email,
            accountCryptographicState: .v1(privateKey: Self.placeholderPrivateKey),
            method: .decryptedKey(decryptedUserKey: userKey),
        ))
        self.client = client
    }

    /// Initializes the SDK client's user crypto with the user key matching the provided password.
    private func initializeCrypto(password: String) async throws {
        try await initializeCrypto(userKey: userKeyStore.userKey(password: password))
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
