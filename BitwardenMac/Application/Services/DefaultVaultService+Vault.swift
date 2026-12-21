import BitwardenSdk
import Foundation
import OSLog

/// The logger for non-fatal vault service conditions, such as ciphers that cannot be decrypted.
/// These are expected conditions and must not go through `OSLogErrorReporter`, which asserts in
/// debug builds.
private let vaultServiceLogger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "BitwardenMac",
    category: "VaultService",
)

extension DefaultVaultService {
    // MARK: Vault Items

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
            do {
                guard let cipher = BitwardenSdk.Cipher(responseModel: stored) else {
                    throw VaultServiceError.serverError("Cipher missing id.")
                }
                let cipherView = try await client.vault().ciphers().decrypt(cipher: cipher)
                items.append(VaultItem(cipherView: cipherView))
            } catch {
                // Mirror the iOS app: surface ciphers that cannot be decrypted with the current
                // user key (such as organization ciphers) as placeholder items instead of failing
                // or hiding the entire vault.
                vaultServiceLogger.error(
                    "Cipher \(stored.id ?? "unknown") could not be decrypted: \(error)",
                )
                items.append(VaultItem(decryptionFailureOf: stored))
            }
        }
        return items
    }

    func save(_ item: VaultItem) async throws {
        let client = try requireClient()
        var cipherView = item.cipherView
        // cipherView.revisionDate = Date()
        let context = try await client.vault().ciphers().encrypt(cipherView: cipherView)

        if isSignedIn {
            // Push the encrypted cipher to the server, then store the server's response.
            // This mirrors the iOS app's `DefaultCipherService.addCipherWithServer`.
            let response = try await performAPI {
                try await self.apiClient.createCipher(context.cipher)
            }
            try upsert(response)
        } else {
            // Offline: store locally only.
            let stored = try CipherDetailsResponseModel(cipher: context.cipher)
            try upsert(stored)
        }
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

    // MARK: Biometric Unlock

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
}
