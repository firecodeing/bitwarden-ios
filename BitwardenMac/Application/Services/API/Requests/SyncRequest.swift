import Foundation
import Networking

// MARK: - SyncRequest

/// A request to get the user's vault data.
struct SyncRequest: Request {
    // MARK: Types

    typealias Response = SyncResponseModel

    // MARK: Properties

    /// The HTTP method for this request.
    let method = HTTPMethod.get

    /// The URL path for this request.
    let path = "/sync"
}

// MARK: - SyncResponseModel

/// API response model for the GET /sync request.
struct SyncResponseModel: JSONResponse, Equatable {
    // MARK: Static Properties

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The user's list of ciphers.
    let ciphers: [CipherDetailsResponseModel]

    /// The user's list of folders.
    let folders: [FolderResponseModel]

    /// The user's profile.
    let profile: ProfileResponseModel?
}

// MARK: - ProfileResponseModel

/// API response model for the user's profile. Field names and optionality mirror the iOS app's
/// `ProfileResponseModel`: the identifier is `id`, and the server may omit the email and security
/// stamp.
struct ProfileResponseModel: Codable, Equatable {
    // MARK: Properties

    /// The user's email address.
    let email: String?

    /// Whether the user has a premium subscription.
    let premium: Bool

    /// The user's security stamp.
    let securityStamp: String?

    /// The identifier for the user.
    let id: String
}

// MARK: - FolderResponseModel

/// API response model for a user's folder.
struct FolderResponseModel: JSONResponse, Equatable {
    // MARK: Static Properties

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The identifier for the folder.
    let id: String

    /// The folder's encrypted name.
    let name: String

    /// The date the folder was last updated.
    let revisionDate: Date
}
