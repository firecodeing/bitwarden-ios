import Foundation
import Networking

// MARK: - ErrorResponseModel

/// An error response returned from an API request.
struct ErrorResponseModel: Codable, Equatable {
    // MARK: Properties

    /// Validation errors returned from the API request.
    let validationErrors: [String: [String]]?

    /// The error message.
    let message: String

    // MARK: Methods

    /// A method that returns the specific validation error or an error message if the validation
    /// error is nil.
    func singleMessage() -> String {
        guard let validationErrors, !validationErrors.isEmpty else { return message }

        return validationErrors.values.first { values in
            !values.isEmpty
        }?.first ?? message
    }
}

// MARK: JSONResponse

extension ErrorResponseModel: JSONResponse {
    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder
}

// MARK: - ResponseValidationErrorModel

/// A response validation error returned from an API request.
struct ResponseValidationErrorModel: Codable, Equatable {
    // MARK: Properties

    /// A string that represents the error code.
    let error: String

    /// A string that provides a description of the error.
    let errorDescription: String?

    /// An `ErrorModel` object that provides more details about the error.
    let errorModel: ErrorModel
}

// MARK: - ErrorModel

/// An error object containing details about an error.
struct ErrorModel: Codable, Equatable {
    // MARK: Properties

    /// A string that provides a message about the error.
    let message: String

    /// A string that represents an object associated with the error.
    let object: String
}

// MARK: JSONResponse

extension ResponseValidationErrorModel: JSONResponse {
    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder
}

// MARK: - ServerError

/// An enumeration of server errors.
enum ServerError: Error, Equatable {
    /// A generic error.
    case error(errorResponse: ErrorResponseModel)

    /// A validation error.
    case validationError(validationErrorResponse: ResponseValidationErrorModel)

    /// A computed property that returns an error message based on the case.
    var message: String {
        switch self {
        case let .error(errorResponse):
            errorResponse.singleMessage()
        case let .validationError(validationErrorResponse):
            validationErrorResponse.errorModel.message
        }
    }
}

// MARK: - ResponseValidationError

/// An error indicating that the response was invalid and didn't contain a successful HTTP status
/// code.
struct ResponseValidationError: Error, Equatable {
    /// The received HTTP response.
    let response: HTTPResponse
}

// MARK: - ResponseValidationHandler

/// A `ResponseHandler` that validates that HTTP responses contain successful (2XX) HTTP status
/// codes or tries to parse the error otherwise, mirroring the shared handler in BitwardenKit.
final class ResponseValidationHandler: ResponseHandler {
    /// Initializes a `ResponseValidationHandler`.
    init() {}

    /// Handles receiving a `HTTPResponse`. The handler can view or modify the response before
    /// returning it to continue to handler chain.
    ///
    /// - Parameter response: The `HTTPResponse` that was received by the `HTTPClient`.
    /// - Returns: The original or modified `HTTPResponse`.
    ///
    func handle(
        _ response: inout HTTPResponse,
        for request: HTTPRequest,
        retryWith: ((HTTPRequest) async throws -> HTTPResponse)?,
    ) async throws -> HTTPResponse {
        guard (200 ..< 300).contains(response.statusCode) else {
            // If the response can be parsed, throw an error containing the response message.
            if let errorResponse = try? ErrorResponseModel(response: response) {
                throw ServerError.error(errorResponse: errorResponse)
            }

            if let validationErrorResponse = try? ResponseValidationErrorModel(response: response) {
                throw ServerError.validationError(validationErrorResponse: validationErrorResponse)
            }

            // Otherwise, throw a generic response validation error.
            throw ResponseValidationError(response: response)
        }
        return response
    }
}
