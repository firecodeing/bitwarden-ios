import BitwardenSdk
import Foundation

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
