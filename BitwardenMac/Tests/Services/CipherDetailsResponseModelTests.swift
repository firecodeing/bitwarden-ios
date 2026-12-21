import XCTest

@testable import BitwardenMac

// MARK: - CipherDetailsResponseModelTests

class CipherDetailsResponseModelTests: BitwardenMacTestCase {
    // MARK: Tests

    /// `CipherDetailsResponseModel` round-trips through ISO-8601 JSON encoding.
    func test_codable_roundTrip() throws {
        let cipher = CipherDetailsResponseModel.fixture(name: "2.Name|AAA=")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode([cipher])

        let decoded = try JSONDecoder.iso8601.decode([CipherDetailsResponseModel].self, from: data)
        XCTAssertEqual(decoded, [cipher])
    }

    /// A decoded cipher preserves its type raw value, organization id, and deleted date.
    func test_codable_preservesFields() throws {
        var cipher = CipherDetailsResponseModel.fixture(name: "2.Name|AAA=", type: 1)
        cipher.organizationId = "org-123"
        cipher.deletedDate = Date(timeIntervalSince1970: 1_700_000_000)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(cipher)

        let decoded = try JSONDecoder.iso8601.decode(CipherDetailsResponseModel.self, from: data)
        XCTAssertEqual(decoded.type, 1)
        XCTAssertEqual(decoded.organizationId, "org-123")
        XCTAssertEqual(decoded.deletedDate, cipher.deletedDate)
        XCTAssertEqual(decoded.login?.username, "2.Username|AAA=")
    }
}
