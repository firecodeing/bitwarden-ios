import Foundation
import Networking

// MARK: - PreLoginRequestModel

/// The request body for a pre login request.
struct PreLoginRequestModel: JSONRequestBody, Equatable {
    // MARK: Static Properties

    static let encoder = JSONEncoder()

    // MARK: Properties

    /// The user's email address.
    var email: String
}

// MARK: - PreLoginResponseModel

/// The response returned from the API upon sending a pre login request.
///
/// Contains information necessary for encrypting the user's password for login.
struct PreLoginResponseModel: Equatable, JSONResponse, KdfConfigProtocol {
    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The type of kdf algorithm to use for encryption.
    var kdf: KdfType

    /// The number of iterations to use with the kdf algorithm.
    var kdfIterations: Int

    /// The amount of memory to use with the kdf algorithm.
    var kdfMemory: Int?

    /// The number of threads to use with the kdf algorithm.
    var kdfParallelism: Int?
}

// MARK: - PreLoginRequest

/// A request to get the KDF configuration for a user's account before logging in.
struct PreLoginRequest: Request {
    // MARK: Types

    typealias Response = PreLoginResponseModel

    // MARK: Properties

    /// The body of the request.
    var body: PreLoginRequestModel? {
        requestModel
    }

    /// The HTTP method for this request.
    let method = HTTPMethod.post

    /// The URL path for this request.
    let path: String = "/accounts/prelogin"

    /// The request details to include in the body of the request.
    let requestModel: PreLoginRequestModel
}
