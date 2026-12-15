import Foundation
import LocalAuthentication
import Security

/// The default `UserKeyStore` implementation backed by the keychain.
///
/// The store keeps a single biometric-protected copy of the signed-in account's decrypted user
/// key, which the vault requires to unlock without the master password.
final class DefaultUserKeyStore: UserKeyStore {
    /// The default keychain service identifier used for all items stored by this store.
    private static let defaultService = "com.bitwarden.mac.vault"

    /// The keychain account identifier for the legacy encrypted user key item, which earlier
    /// versions of the app stored for the local vault and which is removed whenever the store's
    /// items are cleared.
    private static let legacyUserKeyAccount = "user-key"

    /// The keychain account identifier for the legacy email item, which earlier versions of the
    /// app stored for the local vault and which is removed whenever the store's items are
    /// cleared.
    private static let legacyEmailAccount = "email"

    /// The keychain account identifier for the legacy master password item, which older builds
    /// stored in plaintext and which is removed whenever the store's items are cleared.
    private static let legacyMasterPasswordAccount = "master-password"

    /// The keychain account identifier for the biometric-protected user key item.
    private static let biometricKeyAccount = "user-key-biometric"

    /// The keychain service identifier used for all items stored by this store.
    private let service: String

    /// Initializes the store.
    ///
    /// - Parameter service: The keychain service identifier used for all items stored by this
    ///   store, which defaults to the production identifier.
    init(service: String = DefaultUserKeyStore.defaultService) {
        self.service = service
    }

    func removeAll() throws {
        try deleteItem(account: Self.legacyMasterPasswordAccount)
        try deleteItem(account: Self.legacyUserKeyAccount)
        try deleteItem(account: Self.legacyEmailAccount)
        try deleteItem(account: Self.biometricKeyAccount)
    }

    var isBiometricUnlockAvailable: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    var isBiometricUnlockEnabled: Bool {
        (try? biometricKeyExists()) == true
    }

    func storeBiometricKey(_ userKey: String) async throws {
        let context = LAContext()
        let success = try await context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: String(
                localized: "Authenticate to allow unlocking your vault with biometrics.",
                comment: "Prompt reason when enabling biometric unlock.",
            ),
        )
        guard success else {
            throw VaultServiceError.biometryFailed
        }
        try writeBiometricKey(userKey)
    }

    func disableBiometricUnlock() throws {
        try deleteItem(account: Self.biometricKeyAccount)
    }

    func biometricUserKey() async throws -> String {
        guard let key = try readString(account: Self.biometricKeyAccount, context: LAContext()) else {
            throw VaultServiceError.biometryUnavailable
        }
        return key
    }

    /// Writes a user key to the biometric keychain item without evaluating biometrics. This is
    /// only used by unit tests to avoid interactive authentication prompts.
    func writeBiometricKeyForTesting() throws {
        try deleteItem(account: Self.biometricKeyAccount)
        var query = baseQuery(account: Self.biometricKeyAccount)
        query[kSecValueData as String] = Data("test-biometric-key".utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultServiceError.biometryFailed
        }
    }

    /// Whether the biometric-protected user key item exists in the keychain. This performs a
    /// metadata-only query which doesn't trigger a biometric authentication prompt.
    private func biometricKeyExists() throws -> Bool {
        var query = baseQuery(account: Self.biometricKeyAccount)
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw VaultServiceError.biometryFailed
        }
        return status == errSecSuccess
    }

    /// Writes the biometric-protected copy of the user key, which requires biometric
    /// authentication to read.
    ///
    /// - Parameter userKey: The user key to protect.
    private func writeBiometricKey(_ userKey: String) throws {
        try deleteItem(account: Self.biometricKeyAccount)
        var query = baseQuery(account: Self.biometricKeyAccount)
        query[kSecValueData as String] = Data(userKey.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        query[kSecAttrAccessControl as String] = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            .biometryCurrentSet,
            nil,
        )
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultServiceError.biometryFailed
        }
    }

    /// Reads data from the keychain for the provided account.
    ///
    /// - Parameters:
    ///   - account: The keychain account identifier to read.
    ///   - context: An optional local authentication context, which is used to authenticate
    ///     access-controlled items such as the biometric-protected user key.
    private func readData(account: String, context: LAContext? = nil) throws -> Data? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        if let context {
            query[kSecUseAuthenticationContext as String] = context
        }
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status != errSecItemNotFound else { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            if account == Self.biometricKeyAccount {
                throw VaultServiceError.biometryFailed
            }
            throw VaultServiceError.keychainUnavailable
        }
        return data
    }

    /// Reads a string from the keychain for the provided account.
    private func readString(account: String, context: LAContext? = nil) throws -> String? {
        try readData(account: account, context: context).flatMap { String(data: $0, encoding: .utf8) }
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
