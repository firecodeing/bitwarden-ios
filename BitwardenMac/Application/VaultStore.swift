import AppKit
import Foundation
import SwiftUI

/// An object that manages the state of the macOS vault UI and coordinates with the vault service.
@MainActor
final class VaultStore: ObservableObject {
    /// The service which manages the vault.
    private let service: VaultService

    /// The user-configurable settings of the app.
    private let settings: AppSettings

    /// The service which copies values to the system pasteboard.
    private let clipboard: ClipboardService

    /// The service which locks the vault automatically.
    let autoLock: AutoLockService

    /// The current state of the vault.
    @Published private(set) var state: VaultState = .locked

    /// All decrypted vault items.
    @Published private(set) var items: [VaultItem] = []

    /// All decrypted vault folders.
    @Published private(set) var folders: [VaultFolder] = []

    /// The category currently selected in the sidebar.
    @Published var selectedSidebarCategory: SidebarCategory = .allItems {
        didSet { syncSelection() }
    }

    /// The identifier of the folder currently selected in the sidebar, if any. When set, the
    /// category selection is retained so it can be restored when the folder is deselected.
    @Published var selectedFolderID: String? {
        didSet { syncSelection() }
    }

    /// The item currently selected in the sidebar: either a category or a folder.
    var selectedSidebarItem: SidebarSelection {
        get {
            selectedFolderID.map(SidebarSelection.folder) ?? .category(selectedSidebarCategory)
        }
        set {
            switch newValue {
            case .category(let category):
                selectedFolderID = nil
                selectedSidebarCategory = category
            case .folder(let id):
                selectedFolderID = id
            }
        }
    }

    /// The title displayed for the current sidebar selection.
    var selectedTitle: String {
        switch selectedSidebarItem {
        case .category(let category):
            category.localizedTitle
        case .folder(let id):
            folders.first { $0.id == id }?.name
                ?? String(localized: "Folder", comment: "Fallback title for a missing folder.")
        }
    }

    /// The identifier of the vault item currently selected in the list.
    @Published var selectedItemID: String?

    /// The current search text.
    @Published var searchText = "" {
        didSet { syncSelection() }
    }

    /// The item currently being edited, if any. `nil` when no edit sheet is presented.
    @Published var editingItem: VaultItem?

    /// Whether the new item sheet is presented.
    @Published var isAddingItem = false

    /// The category used for a new item when the add item sheet is presented.
    @Published var newItemCategory: VaultItemCategory = .login

    /// The error to display in an alert, if any.
    @Published var alertError: VaultServiceError?

    /// Whether the keyboard shortcuts sheet is presented.
    @Published var isShowingShortcutsSheet = false

    /// The folder form to present in a sheet, if any.
    @Published var folderForm: FolderForm?

    /// Whether a sync with the server is in progress.
    @Published private(set) var isSyncing = false

    /// The vault item matching the current selection, if any.
    var selectedItem: VaultItem? {
        items.first { $0.id == selectedItemID }
    }

    /// The vault items matching the current sidebar selection and search text.
    var filteredItems: [VaultItem] {
        items
            .filter { item in
                if let selectedFolderID {
                    return item.folderId == selectedFolderID && item.deletedDate == nil
                }
                return selectedSidebarCategory.contains(item)
            }
            .filter { item in
                guard !searchText.isEmpty else { return true }
                return item.name.localizedCaseInsensitiveContains(searchText)
                    || item.subtitle?.localizedCaseInsensitiveContains(searchText) == true
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// The number of items in each sidebar category.
    var itemCounts: [SidebarCategory: Int] {
        var counts: [SidebarCategory: Int] = [:]
        for category in SidebarCategory.allCases {
            counts[category] = items.filter(category.contains).count
        }
        return counts
    }

    /// The number of items in each folder, excluding the trash.
    var folderItemCounts: [String: Int] {
        var counts: [String: Int] = [:]
        for item in items where item.deletedDate == nil {
            if let folderId = item.folderId {
                counts[folderId, default: 0] += 1
            }
        }
        return counts
    }


    /// Whether the user is signed in to a Bitwarden account.
    var isSignedIn: Bool {
        service.isSignedIn
    }

    /// The email address of the signed-in account, if any.
    var accountEmail: String? {
        service.accountEmail
    }

    /// The host of the server the vault syncs with.
    var serverHost: String {
        service.serverHost
    }

    /// Initializes the store with the provided services.
    ///
    /// - Parameters:
    ///   - service: The service which manages the vault.
    ///   - settings: The user-configurable settings of the app.
    ///   - clipboard: The service which copies values to the system pasteboard.
    ///   - autoLock: The service which locks the vault automatically.
    init(
        service: VaultService = DefaultVaultService(),
        settings: AppSettings = DefaultAppSettings(),
        clipboard: ClipboardService? = nil,
        autoLock: AutoLockService? = nil,
    ) {
        self.service = service
        self.settings = settings
        self.clipboard = clipboard ?? DefaultClipboard(settings: settings)
        self.autoLock = autoLock ?? AutoLockService()
        self.autoLock.onLock = { [weak self] in self?.lock() }
    }

    /// Unlocks the vault with the provided master password.
    func unlock(password: String) async {
        if await perform({ try await service.unlock(password: password) }) {
            state = .unlocked
            startAutoLock()
            if isSignedIn {
                await sync()
            }
        }
    }

    /// Unlocks the vault by authenticating with biometrics.
    func unlockWithBiometrics() async {
        do {
            try await service.unlockWithBiometrics()
            try await refreshItems()
            state = .unlocked
            startAutoLock()
            if isSignedIn {
                await sync()
            }
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .biometryFailed
        }
    }

    /// Signs in to a Bitwarden account with the provided credentials and syncs the vault.
    ///
    /// - Parameters:
    ///   - email: The email address of the account.
    ///   - password: The master password of the account.
    ///   - serverURL: The base URL of a self-hosted server, or `nil` to use the previously
    ///     configured server or the default Bitwarden server.
    func signIn(email: String, password: String, serverURL: URL?) async {
        guard !password.isEmpty else {
            alertError = .emptyPassword
            return
        }
        if await perform({ try await service.signIn(email: email, password: password, serverURL: serverURL) }) {
            state = .unlocked
            startAutoLock()
        }
    }

    /// Signs out of the Bitwarden account and returns to the appropriate vault state.
    func signOut() async {
        do {
            try await service.signOut()
        } catch let error as VaultServiceError {
            alertError = error
            return
        } catch {
            alertError = .vaultLocked
            return
        }
        autoLock.stop()
        state = .locked
        do {
            try await refreshItems()
        } catch {
            items = []
            folders = []
        }
    }

    /// Syncs the signed-in account's vault with the server.
    func sync() async {
        guard isSignedIn, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        await perform { try await service.sync() }
    }

    /// Creates a folder with the provided name and refreshes the folder list.
    ///
    /// - Parameter name: The name of the folder to create.
    /// - Returns: Whether the folder was created successfully.
    ///
    @discardableResult
    func createFolder(named name: String) async -> Bool {
        await performFolderOperation { try await self.service.createFolder(named: name) }
    }

    /// Renames the provided folder and refreshes the folder list.
    ///
    /// - Parameters:
    ///   - folder: The folder to rename.
    ///   - name: The new name of the folder.
    /// - Returns: Whether the folder was renamed successfully.
    ///
    @discardableResult
    func renameFolder(_ folder: VaultFolder, to name: String) async -> Bool {
        await performFolderOperation { try await self.service.renameFolder(id: folder.id, to: name) }
    }

    /// Deletes the provided folder and refreshes the folder list. Items in the folder are moved
    /// out of it.
    ///
    /// - Parameter folder: The folder to delete.
    /// - Returns: Whether the folder was deleted successfully.
    ///
    @discardableResult
    func deleteFolder(_ folder: VaultFolder) async -> Bool {
        if await performFolderOperation({ try await self.service.deleteFolder(id: folder.id) }) {
            if selectedFolderID == folder.id {
                selectedFolderID = nil
            }
            return true
        }
        return false
    }

    /// Evaluates biometric authentication and, on success, enables biometric unlock.
    ///
    /// - Parameter password: The master password, which is validated before biometrics are
    ///   evaluated.
    /// - Returns: Whether biometric unlock was enabled successfully.
    func enableBiometricUnlock(password: String) async -> Bool {
        do {
            try await service.enableBiometricUnlock(password: password)
            return true
        } catch let error as VaultServiceError {
            alertError = error
            return false
        } catch {
            alertError = .biometryFailed
            return false
        }
    }

    /// Disables biometric unlock.
    func disableBiometricUnlock() {
        try? service.disableBiometricUnlock()
    }

    /// Whether biometric unlock is available on this device and the vault has been created.
    var isBiometricUnlockAvailable: Bool {
        service.isBiometricUnlockAvailable
    }

    /// Whether a biometric-protected copy of the user key has been stored.
    var isBiometricUnlockEnabled: Bool {
        service.isBiometricUnlockEnabled
    }

    /// The interval of inactivity after which the vault is locked automatically.
    var autoLockTimeout: AutoLockTimeout {
        get { settings.autoLockTimeout }
        set {
            settings.autoLockTimeout = newValue
            if state == .unlocked {
                autoLock.timeout = newValue
            }
        }
    }

    /// Whether sensitive clipboard values are cleared after a delay.
    var isClipboardClearEnabled: Bool {
        get { settings.isClipboardClearEnabled }
        set { settings.isClipboardClearEnabled = newValue }
    }

    /// Locks the vault.
    func lock() {
        Task {
            await service.lock()
            items = []
            folders = []
            selectedItemID = nil
            selectedFolderID = nil
            state = .locked
            autoLock.stop()
        }
    }

    /// Saves the provided vault item and refreshes the item list.
    func save(_ item: VaultItem) async {
        await perform { try await service.save(item) }
    }

    /// Moves the provided item to the trash.
    func trash(_ item: VaultItem) async {
        if await perform({ try await service.delete(id: item.id) }), selectedItemID == item.id {
            selectedItemID = nil
        }
    }

    /// Restores the provided item from the trash.
    func restore(_ item: VaultItem) async {
        await perform { try await service.restore(id: item.id) }
    }

    /// Permanently deletes the provided item.
    func deletePermanently(_ item: VaultItem) async {
        if await perform({ try await service.deletePermanently(id: item.id) }), selectedItemID == item.id {
            selectedItemID = nil
        }
    }

    /// Empties the trash.
    func emptyTrash() async {
        await perform { try await service.emptyTrash() }
    }

    /// Presents the add item sheet for the provided category, defaulting to the category
    /// matching the current sidebar selection.
    ///
    /// - Parameter preferred: The category for the new item, if specified.
    func beginAddingItem(preferred: VaultItemCategory? = nil) {
        if let preferred {
            newItemCategory = preferred
        } else {
            newItemCategory = category(for: selectedSidebarCategory)
        }
        isAddingItem = true
    }

    /// Presents the edit sheet for the currently selected item.
    func editSelectedItem() {
        guard let selectedItem else { return }
        editingItem = selectedItem
    }

    /// Moves the currently selected item to the trash, or permanently deletes it when it is
    /// already in the trash.
    func trashSelectedItem() {
        guard let selectedItem else { return }
        if selectedItem.deletedDate == nil {
            Task { await trash(selectedItem) }
        } else {
            Task { await deletePermanently(selectedItem) }
        }
    }

    /// Focuses the search field in the key window, if present.
    func focusSearch() {
        NSApp.keyWindow?.focusSearchField()
    }

    /// Copies the provided value to the system pasteboard.
    ///
    /// - Parameters:
    ///   - value: The value to copy.
    ///   - sensitive: Whether the value is sensitive, and should be cleared from the pasteboard
    ///     after a delay when clipboard clearing is enabled in settings.
    func copyValue(_ value: String?, sensitive: Bool = false) {
        guard let value, !value.isEmpty else { return }
        clipboard.copy(value, sensitive: sensitive)
    }

    /// Starts tracking activity for automatic locking.
    private func startAutoLock() {
        autoLock.timeout = settings.autoLockTimeout
        autoLock.start()
    }

    /// The username of the currently selected login.
    var selectedUsername: String? {
        selectedItem?.login?.username
    }

    /// The password of the currently selected login.
    var selectedPassword: String? {
        selectedItem?.login?.password
    }

    /// The vault item category matching the provided sidebar category.
    ///
    /// - Parameter sidebarCategory: The sidebar category to map.
    private func category(for sidebarCategory: SidebarCategory) -> VaultItemCategory {
        switch sidebarCategory {
        case .logins: .login
        case .creditCards: .card
        case .secureNotes: .secureNote
        case .identities: .identity
        default: .login
        }
    }

    /// Selects the first visible item when the current selection is missing from the list,
    /// matching the behavior of the selection following category and search changes. Deselects
    /// the folder when it no longer exists.
    private func syncSelection() {
        if let selectedFolderID, !folders.contains(where: { $0.id == selectedFolderID }) {
            self.selectedFolderID = nil
            return
        }
        if let selectedItemID, filteredItems.contains(where: { $0.id == selectedItemID }) {
            return
        }
        selectedItemID = filteredItems.first?.id
    }

    /// Runs the provided vault operation, refreshing the item list on success and surfacing any
    /// thrown error in an alert.
    ///
    /// - Parameter operation: The operation to run.
    /// - Returns: Whether the operation completed successfully.
    @discardableResult
    private func perform(_ operation: () async throws -> Void) async -> Bool {
        do {
            try await operation()
            try await refreshItems()
            return true
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
        return false
    }

    /// Runs the provided folder operation, refreshing the item and folder lists on success and
    /// surfacing any thrown error in an alert.
    ///
    /// - Parameter operation: The operation to run.
    /// - Returns: Whether the operation completed successfully.
    @discardableResult
    private func performFolderOperation(_ operation: () async throws -> Void) async -> Bool {
        guard await perform(operation) else { return false }
        do {
            try await refreshFolders()
        } catch let error as VaultServiceError {
            alertError = error
            return false
        } catch {
            alertError = .vaultLocked
            return false
        }
        return true
    }

    /// Refreshes the decrypted item list from the service.
    private func refreshItems() async throws {
        items = try await service.items()
        try await refreshFolders()
        syncSelection()
    }

    /// Refreshes the decrypted folder list from the service.
    private func refreshFolders() async throws {
        folders = try await service.folders()
    }
}
