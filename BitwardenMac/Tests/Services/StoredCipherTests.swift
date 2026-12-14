import XCTest

@testable import BitwardenMac

// MARK: - StoredCipherTests

class StoredCipherTests: BitwardenMacTestCase {
    // MARK: Tests

    /// `StoredCipher` round-trips through ISO-8601 JSON encoding.
    func test_codable_roundTrip() throws {
        let cipher = StoredCipher.fixture(name: "2.Name|AAA=")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode([cipher])

        let decoded = try JSONDecoder.iso8601.decode([StoredCipher].self, from: data)
        XCTAssertEqual(decoded, [cipher])
    }

    /// A decoded cipher preserves its type raw value and deleted date.
    func test_codable_preservesFields() throws {
        var cipher = StoredCipher.fixture(name: "2.Name|AAA=", type: 3)
        cipher.login = StoredLogin(
            username: "2.Username|AAA=",
            password: "2.Password|AAA=",
            totp: nil,
            uris: ["2.Uri|AAA="],
        )
        cipher.deletedDate = Date(timeIntervalSince1970: 1_700_000_000)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(cipher)

        let decoded = try JSONDecoder.iso8601.decode(StoredCipher.self, from: data)
        XCTAssertEqual(decoded.type, 3)
        XCTAssertEqual(decoded.deletedDate, cipher.deletedDate)
        XCTAssertEqual(decoded.login?.username, "2.Username|AAA=")
    }
}
