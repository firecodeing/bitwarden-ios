import Security
import XCTest

@testable import BitwardenMac

// MARK: - DefaultSessionStoreTests

class DefaultSessionStoreTests: BitwardenMacTestCase {
    // MARK: Properties

    var subject: DefaultSessionStore!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        subject = DefaultSessionStore(service: "com.bitwarden.mac.session.tests.\(UUID().uuidString)")
        try? subject.clear()
    }

    override func tearDown() {
        try? subject.clear()
        subject = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `session` is `nil` when no session has been saved.
    func test_session_initiallyNil() {
        XCTAssertNil(subject.session)
    }

    /// A saved session can be read back.
    func test_save_roundTrip() throws {
        let session = Session.fixture()

        try subject.save(session)

        XCTAssertEqual(subject.session, session)
    }

    /// Saving a session replaces any previously saved session.
    func test_save_replacesExistingSession() throws {
        try subject.save(Session.fixture(accessToken: "first"))
        try subject.save(Session.fixture(accessToken: "second"))

        XCTAssertEqual(subject.session?.accessToken, "second")
    }

    /// `clear()` removes the saved session.
    func test_clear() throws {
        try subject.save(.fixture())

        try subject.clear()

        XCTAssertNil(subject.session)
        try subject.clear()
        XCTAssertNil(subject.session)
    }

    /// `session` is `nil` when the keychain contains malformed data.
    func test_session_malformedData() throws {
        let data = Data("not a session".utf8)
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: subject.service,
            kSecAttrAccount as String: "session",
        ]
        query[kSecValueData as String] = data
        XCTAssertEqual(SecItemAdd(query as CFDictionary, nil), errSecSuccess)
        defer { SecItemDelete(query as CFDictionary) }

        XCTAssertNil(subject.session)
    }
}
