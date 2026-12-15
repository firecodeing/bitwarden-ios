import Security
import XCTest

@testable import BitwardenMac

// MARK: - DefaultUserKeyStoreTests

class DefaultUserKeyStoreTests: BitwardenMacTestCase {
    // MARK: Properties

    var service: String!
    var subject: DefaultUserKeyStore!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        service = "com.bitwarden.mac.tests.\(UUID().uuidString)"
        subject = DefaultUserKeyStore(service: service)
    }

    override func tearDown() {
        try? subject.removeAll()

        service = nil
        subject = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `isBiometricUnlockEnabled` is `false` before biometric unlock is set up.
    func test_isBiometricUnlockEnabled_initiallyFalse() {
        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `disableBiometricUnlock()` succeeds when biometric unlock isn't set up.
    func test_disableBiometricUnlock_withoutSetup() throws {
        XCTAssertNoThrow(try subject.disableBiometricUnlock())
    }

    /// `biometricUserKey()` returns the stored user key after biometric authentication.
    func test_biometricUserKey() async throws {
        guard subject.isBiometricUnlockAvailable else {
            throw XCTSkip("Biometric authentication isn't available on this device.")
        }
        try subject.writeBiometricKeyForTesting()

        let userKey = try await subject.biometricUserKey()

        XCTAssertEqual(userKey, "test-biometric-key")
    }

    /// `biometricUserKey()` throws `biometryUnavailable` when no biometric key is stored.
    func test_biometricUserKey_withoutSetup() async {
        await assertAsyncThrows(error: VaultServiceError.biometryUnavailable) {
            try await subject.biometricUserKey()
        }
    }

    /// `removeAll()` clears the biometric-protected user key.
    func test_removeAll_clearsBiometricKey() throws {
        guard subject.isBiometricUnlockAvailable else {
            throw XCTSkip("Biometric authentication isn't available on this device.")
        }
        try subject.writeBiometricKeyForTesting()

        try subject.removeAll()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `removeAll()` removes the legacy keychain items stored by earlier versions of the app for
    /// the local vault.
    func test_removeAll_removesLegacyItems() throws {
        for account in ["user-key", "email", "master-password"] {
            try addLegacyItem(account: account, value: "legacy-value")
        }

        try subject.removeAll()

        for account in ["user-key", "email", "master-password"] {
            XCTAssertEqual(try readLegacyItem(account: account), nil, "Expected item \(account) to be removed.")
        }
    }

    // MARK: Private Methods

    /// Adds a keychain item with the provided account, as an earlier version of the app stored it.
    private func addLegacyItem(account: String, value: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        XCTAssertEqual(status, errSecSuccess)
    }

    /// Reads the keychain item with the provided account.
    private func readLegacyItem(account: String) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else {
            XCTAssertEqual(status, errSecItemNotFound)
            return nil
        }
        return (result as? Data).flatMap { String(data: $0, encoding: .utf8) }
    }
}
