import Foundation

@testable import BitwardenMac

/// A mock `CipherStore` which keeps ciphers in memory.
final class MockCipherStore: CipherStore {
    /// The ciphers returned by `read()`.
    var ciphers: [CipherDetailsResponseModel] = []

    /// The error returned by `read()` and `write(_:)`, if set.
    var error: Error?

    /// The number of times `read()` was called.
    private(set) var readCallCount = 0

    /// The ciphers passed to `write(_:)`.
    private(set) var writtenCiphers: [[CipherDetailsResponseModel]] = []

    func read() throws -> [CipherDetailsResponseModel] {
        readCallCount += 1
        if let error { throw error }
        return ciphers
    }

    func write(_ ciphers: [CipherDetailsResponseModel]) throws {
        if let error { throw error }
        writtenCiphers.append(ciphers)
        self.ciphers = ciphers
    }
}
