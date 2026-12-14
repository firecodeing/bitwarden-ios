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

    /// `hasMasterPassword` is `false` before the vault is created.
    func test_hasMasterPassword_beforeCreateVault() {
        XCTAssertFalse(subject.hasMasterPassword)
    }

    /// `createVault(email:password:)` stores the email and an encrypted user key.
    func test_createVault() throws {
        try subject.createVault(email: "user@example.com", password: "password123")

        XCTAssertTrue(subject.hasMasterPassword)
        XCTAssertEqual(subject.email, "user@example.com")
        let userKey = try subject.userKey(password: "password123")
        XCTAssertFalse(userKey.isEmpty)
    }

    /// `createVault(email:password:)` replaces any previously stored vault secrets.
    func test_createVault_replacesExistingVault() throws {
        try subject.createVault(email: "old@example.com", password: "old-password")
        try subject.createVault(email: "user@example.com", password: "password123")

        XCTAssertEqual(subject.email, "user@example.com")
        XCTAssertNoThrow(try subject.userKey(password: "password123"))
    }

    /// `userKey(password:)` throws `incorrectPassword` when the password doesn't match.
    func test_userKey_incorrectPassword() throws {
        try subject.createVault(email: "user@example.com", password: "password123")

        XCTAssertThrowsError(try subject.userKey(password: "wrong-password")) { error in
            XCTAssertEqual(error as? VaultServiceError, .incorrectPassword)
        }
    }

    /// `userKey(password:)` throws `vaultLocked` when the vault hasn't been created.
    func test_userKey_vaultNotCreated() {
        XCTAssertThrowsError(try subject.userKey(password: "password123")) { error in
            XCTAssertEqual(error as? VaultServiceError, .vaultLocked)
        }
    }

    /// `createVault(email:password:)` never stores the master password in the keychain in
    /// plaintext.
    func test_createVault_doesNotStorePlaintextPassword() throws {
        try subject.createVault(email: "user@example.com", password: "password123")

        let itemsQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(itemsQuery as CFDictionary, &result)
        XCTAssertEqual(status, errSecSuccess)
        let items = (result as? [[String: Any]]) ?? []
        XCTAssertGreaterThan(items.count, 0)

        let storedData = items.compactMap { item -> Data? in
            guard let account = item[kSecAttrAccount as String] as? String else { return nil }
            let dataQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            var dataResult: AnyObject?
            guard SecItemCopyMatching(dataQuery as CFDictionary, &dataResult) == errSecSuccess else {
                return nil
            }
            return dataResult as? Data
        }.reduce(Data(), +)
        XCTAssertNil(String(data: storedData, encoding: .utf8)?.range(of: "password123"))
    }

    /// `removeAll()` clears the master password, email, and user key.
    func test_removeAll() throws {
        try subject.createVault(email: "user@example.com", password: "password123")

        try subject.removeAll()

        XCTAssertFalse(subject.hasMasterPassword)
        XCTAssertNil(subject.email)
    }

    /// `removeAll()` also clears the biometric-protected user key.
    func test_removeAll_clearsBiometricKey() throws {
        try subject.createVault(email: "user@example.com", password: "password123")
        guard subject.isBiometricUnlockAvailable else {
            throw XCTSkip("Biometric authentication isn't available on this device.")
        }
        try subject.writeBiometricKeyForTesting()

        try subject.removeAll()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `isBiometricUnlockEnabled` is `false` before biometric unlock is set up.
    func test_isBiometricUnlockEnabled_initiallyFalse() {
        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `disableBiometricUnlock()` succeeds when biometric unlock isn't set up.
    func test_disableBiometricUnlock_withoutSetup() throws {
        XCTAssertNoThrow(try subject.disableBiometricUnlock())
    }

    /// `enableBiometricUnlock(password:)` throws `incorrectPassword` for a mismatching password
    /// before evaluating biometrics.
    func test_enableBiometricUnlock_incorrectPassword() async {
        try? subject.createVault(email: "user@example.com", password: "password123")

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await subject.enableBiometricUnlock(password: "wrong-password")
        }
        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `enableBiometricUnlock(password:)` stores a biometric-protected user key when biometrics
    /// are available and authentication succeeds.
    func test_enableBiometricUnlock_success() async throws {
        try subject.createVault(email: "user@example.com", password: "password123")
        guard subject.isBiometricUnlockAvailable else {
            throw XCTSkip("Biometric authentication isn't available on this device.")
        }

        try await subject.enableBiometricUnlock(password: "password123")

        XCTAssertTrue(subject.isBiometricUnlockEnabled)
    }

    /// `biometricUserKey()` returns the stored user key after biometric authentication.
    func test_biometricUserKey() async throws {
        try subject.createVault(email: "user@example.com", password: "password123")
        guard subject.isBiometricUnlockAvailable else {
            throw XCTSkip("Biometric authentication isn't available on this device.")
        }
        try await subject.enableBiometricUnlock(password: "password123")

        let userKey = try await subject.biometricUserKey()

        let expected = try subject.userKey(password: "password123")
        XCTAssertEqual(userKey, expected)
    }

    /// `biometricUserKey()` throws `biometryUnavailable` when no biometric key is stored.
    func test_biometricUserKey_withoutSetup() async {
        await assertAsyncThrows(error: VaultServiceError.biometryUnavailable) {
            try await subject.biometricUserKey()
        }
    }
}
