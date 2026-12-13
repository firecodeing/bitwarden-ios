import Foundation
import Security

/// A store which persists the local vault's secrets in the keychain.
protocol UserKeyStore: AnyObject {
    /// Whether the vault has been created and a master password has been stored.
    var hasMasterPassword: Bool { get }

    /// The email address associated with the local vault, if set.
    var email: String? { get }

    /// Creates the vault by storing the provided email and master password and generating a
    /// random user key.
    func createVault(email: String, password: String) throws

    /// Returns the decrypted user key if the provided password matches the stored master
    /// password, otherwise throws `VaultServiceError.incorrectPassword`.
    func userKey(password: String) throws -> String

    /// Removes all vault secrets from the keychain.
    func removeAll() throws
}

/// The default `UserKeyStore` implementation backed by the keychain.
final class DefaultUserKeyStore: UserKeyStore {
    /// The keychain service identifier used for all items stored by this store.
    private static let service = "com.bitwarden.mac.vault"

    /// The keychain account identifier for the master password item.
    private static let masterPasswordAccount = "master-password"

    /// The keychain account identifier for the user key item.
    private static let userKeyAccount = "user-key"

    /// The keychain account identifier for the email item.
    private static let emailAccount = "email"

    var hasMasterPassword: Bool {
        (try? readString(account: Self.masterPasswordAccount)) != nil
    }

    var email: String? {
        try? readString(account: Self.emailAccount)
    }

    func createVault(email: String, password: String) throws {
        try removeAll()
        try writeString(password, account: Self.masterPasswordAccount)
        try writeString(email, account: Self.emailAccount)
        var keyBytes = [UInt8](repeating: 0, count: 64)
        let status = SecRandomCopyBytes(kSecRandomDefault, keyBytes.count, &keyBytes)
        guard status == errSecSuccess else {
            throw VaultServiceError.incorrectPassword
        }
        try writeString(Data(keyBytes).base64EncodedString(), account: Self.userKeyAccount)
    }

    func userKey(password: String) throws -> String {
        guard let storedPassword = try readString(account: Self.masterPasswordAccount) else {
            throw VaultServiceError.vaultLocked
        }
        guard storedPassword == password else {
            throw VaultServiceError.incorrectPassword
        }
        guard let userKey = try readString(account: Self.userKeyAccount) else {
            throw VaultServiceError.vaultLocked
        }
        return userKey
    }

    func removeAll() throws {
        try deleteItem(account: Self.masterPasswordAccount)
        try deleteItem(account: Self.userKeyAccount)
        try deleteItem(account: Self.emailAccount)
    }

    /// Reads a string from the keychain for the provided account.
    private func readString(account: String) throws -> String? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status != errSecItemNotFound else { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw VaultServiceError.vaultLocked
        }
        return String(data: data, encoding: .utf8)
    }

    /// Writes a string to the keychain for the provided account, replacing any existing item.
    private func writeString(_ value: String, account: String) throws {
        try deleteItem(account: account)
        var query = baseQuery(account: account)
        query[kSecValueData as String] = Data(value.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultServiceError.vaultLocked
        }
    }

    /// Deletes the keychain item for the provided account, ignoring missing items.
    private func deleteItem(account: String) throws {
        let status = SecItemDelete(baseQuery(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw VaultServiceError.vaultLocked
        }
    }

    /// The base keychain query for the provided account.
    private func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: account,
        ]
    }
}
