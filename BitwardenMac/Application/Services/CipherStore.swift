import Foundation

/// A store which persists SDK-encrypted ciphers as JSON on disk.
protocol CipherStore: AnyObject {
    /// Returns all stored ciphers.
    func read() throws -> [StoredCipher]

    /// Replaces the stored ciphers with the provided list.
    func write(_ ciphers: [StoredCipher]) throws
}
