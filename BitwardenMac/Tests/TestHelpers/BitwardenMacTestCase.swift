import XCTest

@testable import BitwardenMac

/// The base class for the macOS app's unit tests.
class BitwardenMacTestCase: XCTestCase {
    /// Asserts that an asynchronous block of code will throw a specific error. The test will fail
    /// if the block does not throw an error or if the error thrown does not equal the provided
    /// error.
    ///
    /// - Note: This method does not rethrow the error thrown by `block`.
    ///
    /// - Parameters:
    ///   - error: The specific error that must be thrown by `block`.
    ///   - block: The block to be executed. This block is run asynchronously.
    ///   - file: The file in which the failure occurred.
    ///   - line: The line number on which this function was called from.
    func assertAsyncThrows<E: Error & Equatable>(
        error: E,
        file: StaticString = #file,
        line: UInt = #line,
        _ block: () async throws -> Void,
    ) async {
        do {
            try await block()
            XCTFail("The block did not throw an error.", file: file, line: line)
        } catch let caughtError as E {
            XCTAssertEqual(caughtError, error, file: file, line: line)
        } catch let caughtError {
            XCTFail(
                "The error caught (\(caughtError)) does not match the type of error provided (\(error)).",
                file: file,
                line: line,
            )
        }
    }
}
