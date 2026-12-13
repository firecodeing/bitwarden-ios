import CommonCrypto
import CryptoKit
import Foundation
import Security

/// The user key as stored in the keychain: a random salt and the user key sealed with a key
/// derived from the master password.
private struct ProtectedUserKey: Codable {
    /// The salt used to derive the key-encryption key from the master password.
    var salt: Data

    /// The AES-GCM sealed box containing the user key, in combined representation.
    var sealedUserKey: Data
}

/// The default `UserKeyStore` implementation backed by the keychain.
///
/// The master password is never persisted. Instead, a random user key is sealed with AES-GCM
/// using a key derived from the master password with PBKDF2, so unlocking both verifies the
/// password and recovers the user key.
final class DefaultUserKeyStore: UserKeyStore {
    /// The default keychain service identifier used for all items stored by this store.
    private static let defaultService = "com.bitwarden.mac.vault"

    /// The number of PBKDF2 iterations used to derive the key-encryption key from the master
    /// password.
    private static let kdfIterations: UInt32 = 600_000

    /// The keychain account identifier for the encrypted user key item.
    private static let userKeyAccount = "user-key"

    /// The keychain account identifier for the email item.
    private static let emailAccount = "email"

    /// The keychain account identifier for the legacy master password item, which older builds
    /// stored in plaintext and which is removed whenever the vault's secrets are cleared.
    private static let legacyMasterPasswordAccount = "master-password"

    /// The keychain service identifier used for all items stored by this store.
    private let service: String

    /// Initializes the store.
    ///
    /// - Parameter service: The keychain service identifier used for all items stored by this
    ///   store, which defaults to the production identifier.
    init(service: String = DefaultUserKeyStore.defaultService) {
        self.service = service
    }

    var hasMasterPassword: Bool {
        (try? readData(account: Self.userKeyAccount)) != nil
    }

    var email: String? {
        try? readString(account: Self.emailAccount)
    }

    func createVault(email: String, password: String) throws {
        try removeAll()
        try writeString(email, account: Self.emailAccount)

        var userKey = Data(count: 64)
        let keyStatus = userKey.withUnsafeMutableBytes { buffer in
            SecRandomCopyBytes(kSecRandomDefault, buffer.count, buffer.baseAddress!)
        }
        guard keyStatus == errSecSuccess else {
            throw VaultServiceError.keychainUnavailable
        }

        var salt = Data(count: 16)
        let saltStatus = salt.withUnsafeMutableBytes { buffer in
            SecRandomCopyBytes(kSecRandomDefault, buffer.count, buffer.baseAddress!)
        }
        guard saltStatus == errSecSuccess else {
            throw VaultServiceError.keychainUnavailable
        }

        let sealed = try AES.GCM.seal(userKey, using: Self.deriveKey(password: password, salt: salt))
        guard let sealedUserKey = sealed.combined else {
            throw VaultServiceError.keychainUnavailable
        }
        let protected = ProtectedUserKey(salt: salt, sealedUserKey: sealedUserKey)
        try writeData(try JSONEncoder().encode(protected), account: Self.userKeyAccount)
    }

    func userKey(password: String) throws -> String {
        guard let storedData = try readData(account: Self.userKeyAccount) else {
            throw VaultServiceError.vaultLocked
        }
        guard let protected = try? JSONDecoder().decode(ProtectedUserKey.self, from: storedData) else {
            throw VaultServiceError.keychainUnavailable
        }
        let key = Self.deriveKey(password: password, salt: protected.salt)
        do {
            let sealed = try AES.GCM.SealedBox(combined: protected.sealedUserKey)
            let userKey = try AES.GCM.open(sealed, using: key)
            return userKey.base64EncodedString()
        } catch {
            throw VaultServiceError.incorrectPassword
        }
    }

    func removeAll() throws {
        try deleteItem(account: Self.legacyMasterPasswordAccount)
        try deleteItem(account: Self.userKeyAccount)
        try deleteItem(account: Self.emailAccount)
    }

    /// Derives a key-encryption key from the master password and salt using PBKDF2-HMAC-SHA256.
    ///
    /// - Parameters:
    ///   - password: The master password.
    ///   - salt: The random salt stored alongside the encrypted user key.
    /// - Returns: The 32-byte key-encryption key.
    private static func deriveKey(password: String, salt: Data) -> SymmetricKey {
        var derivedKey = [UInt8](repeating: 0, count: 32)
        let passwordData = Data(password.utf8)
        let status = derivedKey.withUnsafeMutableBytes { derivedBuffer in
            passwordData.withUnsafeBytes { passwordBuffer in
                salt.withUnsafeBytes { saltBuffer in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBuffer.baseAddress?.assumingMemoryBound(to: Int8.self),
                        passwordData.count,
                        saltBuffer.baseAddress?.assumingMemoryBound(to: UInt8.self),
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        Self.kdfIterations,
                        derivedBuffer.baseAddress?.assumingMemoryBound(to: UInt8.self),
                        derivedKey.count,
                    )
                }
            }
        }
        precondition(status == Int32(kCCSuccess), "PBKDF2 key derivation failed with status \(status)")
        return SymmetricKey(data: derivedKey)
    }

    /// Reads data from the keychain for the provided account.
    private func readData(account: String) throws -> Data? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status != errSecItemNotFound else { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw VaultServiceError.keychainUnavailable
        }
        return data
    }

    /// Reads a string from the keychain for the provided account.
    private func readString(account: String) throws -> String? {
        readData(account: account).flatMap { String(data: $0, encoding: .utf8) }
    }

    /// Writes data to the keychain for the provided account, replacing any existing item.
    private func writeData(_ data: Data, account: String) throws {
        try deleteItem(account: account)
        var query = baseQuery(account: account)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultServiceError.keychainUnavailable
        }
    }

    /// Writes a string to the keychain for the provided account, replacing any existing item.
    private func writeString(_ value: String, account: String) throws {
        try writeData(Data(value.utf8), account: account)
    }

    /// Deletes the keychain item for the provided account, ignoring missing items.
    private func deleteItem(account: String) throws {
        let status = SecItemDelete(baseQuery(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw VaultServiceError.keychainUnavailable
        }
    }

    /// The base keychain query for the provided account.
    private func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
