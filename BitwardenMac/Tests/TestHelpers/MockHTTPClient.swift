import Foundation
import Networking
import XCTest

@testable import BitwardenMac

// MARK: - MockHTTPClient

/// A mock `HTTPClient` which records requests and returns pre-configured responses.
final class MockHTTPClient: HTTPClient, @unchecked Sendable {
    // MARK: Properties

    /// The result returned by `send(_:)`.
    var sendResult: Result<HTTPResponse, Error> = .success(
        HTTPResponse(
            url: URL(string: "https://example.com")!,
            statusCode: 200,
            headers: [:],
            body: Data("{}".utf8),
            requestID: UUID(),
        ),
    )

    /// The requests passed to `send(_:)`.
    private(set) var requests: [HTTPRequest] = []

    // MARK: HTTPClient

    func download(from urlRequest: URLRequest) async throws -> URL {
        XCTFail("download(from:) was not expected to be called.")
        throw URLError(.unsupportedURL)
    }

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        requests.append(request)
        return try sendResult.get()
    }
}

// MARK: - MockHTTPClient.Factory

extension MockHTTPClient {
    /// Creates a successful `HTTPResponse` with the provided status code and JSON body.
    ///
    /// - Parameters:
    ///   - statusCode: The status code of the response.
    ///   - json: The JSON string used as the body of the response.
    /// - Returns: The `HTTPResponse`.
    ///
    static func response(statusCode: Int = 200, json: String) -> HTTPResponse {
        HTTPResponse(
            url: URL(string: "https://example.com")!,
            statusCode: statusCode,
            headers: [:],
            body: Data(json.utf8),
            requestID: UUID(),
        )
    }
}
