import Foundation

/// A store which persists SDK-encrypted folders as JSON on disk.
protocol FolderStore: AnyObject {
    /// Returns all stored folders.
    func read() throws -> [StoredFolder]

    /// Replaces the stored folders with the provided list.
    func write(_ folders: [StoredFolder]) throws
}
