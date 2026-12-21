import Foundation

/// The default `CipherStore` implementation backed by a JSON file in Application Support.
final class DefaultCipherStore: CipherStore {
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
            self.fileURL = directory.appendingPathComponent("ciphers.json")
        }
    }

    func read() throws -> [CipherDetailsResponseModel] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder.iso8601.decode([CipherDetailsResponseModel].self, from: data)
    }

    func write(_ ciphers: [CipherDetailsResponseModel]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        let data = try encoder.encode(ciphers)
        try data.write(to: fileURL, options: .atomic)
    }
}
