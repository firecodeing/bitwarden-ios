import BitwardenSdk
import Foundation
import OSLog

/// The logger for non-fatal vault service conditions, such as folders that cannot be decrypted.
private let folderServiceLogger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "BitwardenMac",
    category: "VaultService",
)

extension DefaultVaultService {
    // MARK: Folders

    func folders() async throws -> [VaultFolder] {
        let client = try requireClient()
        return try folderStore.read().compactMap { stored in
            do {
                let view = try client.vault().folders().decrypt(folder: Folder(
                    id: Self.sdkFolderId(stored.id),
                    name: stored.name ?? "",
                    revisionDate: stored.revisionDate,
                ))
                return VaultFolder(
                    id: stored.id ?? UUID().uuidString,
                    name: view.name,
                    revisionDate: stored.revisionDate,
                )
            } catch {
                // Skip folders that cannot be decrypted instead of failing the entire list.
                folderServiceLogger.error(
                    "Skipping folder \(stored.id ?? "unknown") that could not be decrypted: \(error)",
                )
                return nil
            }
        }
    }

    @discardableResult
    func createFolder(named name: String) async throws -> String {
        let client = try requireClient()
        let folder = try client.vault().folders().encrypt(folder: FolderView(id: nil, name: name, revisionDate: Date()))
        var stored: StoredFolder
        if isSignedIn {
            let response = try await performAPI {
                try await self.apiClient.createFolder(FolderRequestModel(name: folder.name))
            }
            stored = StoredFolder(responseModel: response)
        } else {
            stored = StoredFolder(id: UUID().uuidString, name: folder.name, revisionDate: folder.revisionDate)
        }
        try upsertFolder(stored)
        guard let id = stored.id else { throw VaultServiceError.serverError(String(
            localized: "The folder response did not include an identifier.",
            comment: "Message for a folder response missing its identifier.",
        )) }
        return id
    }

    func renameFolder(id: String, to name: String) async throws {
        let client = try requireClient()
        guard let stored = try folderStore.read().first(where: { $0.id == id }) else { return }
        let folder = try client.vault().folders().encrypt(folder: FolderView(
            id: Self.sdkFolderId(id),
            name: name,
            revisionDate: stored.revisionDate,
        ))
        var updated: StoredFolder
        if isSignedIn {
            let response = try await performAPI {
                try await self.apiClient.updateFolder(id: id, folder: FolderRequestModel(name: folder.name))
            }
            updated = StoredFolder(responseModel: response)
        } else {
            updated = StoredFolder(id: id, name: folder.name, revisionDate: Date())
        }
        try upsertFolder(updated)
    }

    func deleteFolder(id: String) async throws {
        try requireClient()
        if isSignedIn {
            try await performAPI {
                try await self.apiClient.deleteFolder(id: id)
            }
        }
        try folderStore.write(folderStore.read().filter { $0.id != id })

        // Moving items out of the deleted folder mirrors the server, which clears the folder
        // assignment of any cipher contained in a deleted folder.
        var ciphers = try cipherStore.read()
        var changed = false
        for index in ciphers.indices where ciphers[index].folderId == id {
            ciphers[index].folderId = nil
            changed = true
        }
        if changed {
            try cipherStore.write(ciphers)
        }
    }

    // MARK: Private Methods

    /// Inserts the provided folder into the store, replacing any existing folder with the same id.
    private func upsertFolder(_ folder: StoredFolder) throws {
        var folders = try folderStore.read()
        if let id = folder.id, let index = folders.firstIndex(where: { $0.id == id }) {
            folders[index] = folder
        } else {
            folders.append(folder)
        }
        try folderStore.write(folders)
    }
}
