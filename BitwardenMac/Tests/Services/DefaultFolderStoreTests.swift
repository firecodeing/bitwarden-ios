import XCTest

@testable import BitwardenMac

// MARK: - DefaultFolderStoreTests

class DefaultFolderStoreTests: BitwardenMacTestCase {
    // MARK: Properties

    var fileURL: URL!
    var subject: DefaultFolderStore!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("bitwarden-mac-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("folders.json")
        subject = DefaultFolderStore(fileURL: fileURL)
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
        let folders = try subject.read()
        XCTAssertTrue(folders.isEmpty)
    }

    /// `write(_:)` followed by `read()` returns the written folders.
    func test_writeRead_roundTrip() throws {
        let folder = StoredFolder.fixture()
        try subject.write([folder])

        let folders = try subject.read()
        XCTAssertEqual(folders, [folder])
    }

    /// `write(_:)` replaces any previously stored folders.
    func test_write_replacesPreviousContents() throws {
        try subject.write([StoredFolder.fixture(id: "1")])
        try subject.write([StoredFolder.fixture(id: "2")])

        let folders = try subject.read()
        XCTAssertEqual(folders.map(\.id), ["2"])
    }
}
