import Foundation

/// A decrypted vault folder.
struct VaultFolder: Identifiable, Equatable {
    /// The identifier of the folder.
    let id: String

    /// The name of the folder.
    let name: String

    /// The date the folder was last revised.
    let revisionDate: Date

    /// Creates a decrypted vault folder.
    init(id: String, name: String, revisionDate: Date = Date(timeIntervalSince1970: 0)) {
        self.id = id
        self.name = name
        self.revisionDate = revisionDate
    }
}

// MARK: - FolderForm

/// The folder form to present in a sheet: either creating a new folder or renaming an existing
/// folder.
enum FolderForm: Identifiable {
    /// A form for creating a new folder.
    case create

    /// A form for renaming an existing folder.
    case rename(VaultFolder)

    /// The identifier of the form.
    var id: String {
        switch self {
        case .create: "create"
        case .rename(let folder): folder.id
        }
    }

    /// The localized title of the form's sheet.
    var localizedTitle: String {
        switch self {
        case .create:
            String(localized: "New Folder", comment: "Title for the new folder sheet.")
        case .rename:
            String(localized: "Rename Folder", comment: "Title for the rename folder sheet.")
        }
    }
}
