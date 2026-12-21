import Foundation

// MARK: - StoredFolder + FolderResponseModel

extension StoredFolder {
    /// Creates a snapshot of a folder from the API's sync response model.
    ///
    /// - Parameter responseModel: The API response model for the folder.
    init(responseModel: FolderResponseModel) {
        id = responseModel.id
        name = responseModel.name
        revisionDate = responseModel.revisionDate
    }
}
