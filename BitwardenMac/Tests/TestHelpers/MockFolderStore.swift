import Foundation

@testable import BitwardenMac

/// A mock `FolderStore` which keeps folders in memory.
final class MockFolderStore: FolderStore {
    /// The folders returned by `read()`.
    var folders: [StoredFolder] = []

    /// The error returned by `read()` and `write(_:)`, if set.
    var error: Error?

    /// The number of times `read()` was called.
    private(set) var readCallCount = 0

    /// The folders passed to `write(_:)`.
    private(set) var writtenFolders: [[StoredFolder]] = []

    func read() throws -> [StoredFolder] {
        readCallCount += 1
        if let error { throw error }
        return folders
    }

    func write(_ folders: [StoredFolder]) throws {
        if let error { throw error }
        writtenFolders.append(folders)
        self.folders = folders
    }
}
