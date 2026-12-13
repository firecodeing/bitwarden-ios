import Foundation

@testable import BitwardenMac

extension StoredFolder {
    /// A fixture matching the provided name.
    static func fixture(
        id: String? = "folder-1",
        name: String? = "2.Folder|AAA=",
    ) -> StoredFolder {
        StoredFolder(
            id: id,
            name: name,
            revisionDate: Date(timeIntervalSince1970: 1_700_000_000),
        )
    }
}
