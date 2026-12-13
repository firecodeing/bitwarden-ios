import Foundation
import Networking

// MARK: - FolderRequestModel

/// The request body for creating or updating a folder.
struct FolderRequestModel: JSONRequestBody, Equatable {
    // MARK: Static Properties

    static let encoder = JSONEncoder()

    // MARK: Properties

    /// The encrypted name of the folder.
    var name: String
}

// MARK: - CreateFolderRequest

/// A request to create a folder.
struct CreateFolderRequest: Request {
    // MARK: Types

    typealias Response = FolderResponseModel

    // MARK: Properties

    /// The body of the request.
    var body: FolderRequestModel? {
        requestModel
    }

    /// The HTTP method for this request.
    let method = HTTPMethod.post

    /// The URL path for this request.
    let path = "/folders"

    /// The request details to include in the body of the request.
    let requestModel: FolderRequestModel
}

// MARK: - UpdateFolderRequest

/// A request to update a folder.
struct UpdateFolderRequest: Request {
    // MARK: Types

    typealias Response = FolderResponseModel

    // MARK: Properties

    /// The body of the request.
    var body: FolderRequestModel? {
        requestModel
    }

    /// The HTTP method for this request.
    let method = HTTPMethod.put

    /// The URL path for this request.
    let path: String

    /// The request details to include in the body of the request.
    let requestModel: FolderRequestModel

    /// Initializes an update folder request.
    ///
    /// - Parameters:
    ///   - id: The identifier of the folder to update.
    ///   - requestModel: The request details to include in the body of the request.
    init(id: String, requestModel: FolderRequestModel) {
        path = "/folders/\(id)"
        self.requestModel = requestModel
    }
}

// MARK: - DeleteFolderRequest

/// A request to delete a folder.
struct DeleteFolderRequest: Request {
    // MARK: Types

    typealias Response = EmptyResponse

    // MARK: Properties

    /// The HTTP method for this request.
    let method = HTTPMethod.delete

    /// The URL path for this request.
    let path: String

    /// Initializes a delete folder request.
    ///
    /// - Parameter id: The identifier of the folder to delete.
    init(id: String) {
        path = "/folders/\(id)"
    }
}
