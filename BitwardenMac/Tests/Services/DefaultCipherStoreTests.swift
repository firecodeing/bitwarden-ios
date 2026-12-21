import XCTest

@testable import BitwardenMac

// MARK: - DefaultCipherStoreTests

class DefaultCipherStoreTests: BitwardenMacTestCase {
    // MARK: Properties

    var fileURL: URL!
    var subject: DefaultCipherStore!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("bitwarden-mac-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("ciphers.json")
        subject = DefaultCipherStore(fileURL: fileURL)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())

        fileURL = nil
        subject = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `read()` returns an empty list when the backing file doesn't exist.
    func test_read_emptyStore() throws {
        let ciphers = try subject.read()
        XCTAssertTrue(ciphers.isEmpty)
    }

    /// `write(_:)` followed by `read()` returns the written ciphers.
    func test_writeRead_roundTrip() throws {
        let cipher = CipherDetailsResponseModel.fixture(name: "2.Name|AAA=")
        try subject.write([cipher])

        let ciphers = try subject.read()
        XCTAssertEqual(ciphers, [cipher])
    }

    /// `write(_:)` replaces any previously stored ciphers.
    func test_write_replacesPreviousContents() throws {
        try subject.write([CipherDetailsResponseModel.fixture(name: "2.First|AAA=")])
        try subject.write([CipherDetailsResponseModel.fixture(name: "2.Second|AAA=")])

        let ciphers = try subject.read()
        XCTAssertEqual(ciphers.count, 1)
        XCTAssertEqual(ciphers[0].name, "2.Second|AAA=")
    }

    /// Ciphers are persisted as ISO-8601 encoded JSON, matching the SDK's `DateTime` format.
    func test_write_iso8601Dates() throws {
        let cipher = CipherDetailsResponseModel.fixture(name: "2.Name|AAA=")
        try subject.write([cipher])

        let data = try Data(contentsOf: fileURL)
        XCTAssertTrue(String(bytes: data, encoding: .utf8)?.contains("creationDate") == true)
        let decoded = try JSONDecoder.iso8601.decode([CipherDetailsResponseModel].self, from: data)
        XCTAssertEqual(decoded, [cipher])
    }
}
