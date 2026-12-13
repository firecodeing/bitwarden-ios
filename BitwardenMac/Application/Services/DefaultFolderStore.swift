import Foundation

/// The default `FolderStore` implementation backed by a JSON file in Application Support.
final class DefaultFolderStore: FolderStore {
    /// The URL of the JSON file backing the store.
    private let fileURL: URL

    /// An optional URL overriding the default storage location, for testing.
    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("BitwardenMac", isDirectory: true)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            self.fileURL = directory.appendingPathComponent("folders.json")
        }
    }

    func read() throws -> [StoredFolder] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder.iso8601.decode([StoredFolder].self, from: data)
    }

    func write(_ folders: [StoredFolder]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        let data = try encoder.encode(folders)
        try data.write(to: fileURL, options: .atomic)
    }
}
