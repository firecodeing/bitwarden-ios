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

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        XCTAssertEqual(status, errSecSuccess)
        let items = (result as? [[String: Any]]) ?? []
        XCTAssertGreaterThan(items.count, 0)
        let storedData = items.compactMap { $0[kSecValueData as String] as? Data }.reduce(Data(), +)
        XCTAssertNil(String(data: storedData, encoding: .utf8)?.range(of: "password123"))
    }

    /// `removeAll()` clears the master password, email, and user key.
    func test_removeAll() throws {
        try subject.createVault(email: "user@example.com", password: "password123")

        try subject.removeAll()

        XCTAssertFalse(subject.hasMasterPassword)
        XCTAssertNil(subject.email)
    }
}
