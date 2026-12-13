import AppKit
import Foundation
import SwiftUI

/// An object that manages the state of the macOS vault UI and coordinates with the vault service.
@MainActor
final class VaultStore: ObservableObject {
    /// The service which manages the vault.
    private let service: VaultService

    /// The current state of the vault.
    @Published private(set) var state: VaultState = .locked

    /// All decrypted vault items.
    @Published private(set) var items: [VaultItem] = []

    /// The category currently selected in the sidebar.
    @Published var selectedSidebarCategory: SidebarCategory = .allItems {
        didSet { syncSelection() }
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

    /// The vault item matching the current selection, if any.
    var selectedItem: VaultItem? {
        items.first { $0.id == selectedItemID }
    }

    /// The vault items matching the current sidebar category and search text.
    var filteredItems: [VaultItem] {
        items
            .filter { selectedSidebarCategory.contains($0) }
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

    /// Whether a vault exists and can be unlocked.
    var isVaultCreated: Bool {
        service.isVaultCreated
    }

    /// Initializes the store with the provided vault service.
    ///
    /// - Parameter service: The service which manages the vault.
    init(service: VaultService = DefaultVaultService()) {
        self.service = service
        state = service.isVaultCreated ? .locked : .settingUp
    }

    /// Creates a new vault with the provided email and master password.
    func createVault(email: String, password: String, confirmPassword: String) async {
        guard !password.isEmpty else {
            alertError = .emptyPassword
            return
        }
        guard password == confirmPassword else {
            alertError = .passwordMismatch
            return
        }
        do {
            try await service.createVault(email: email, password: password)
            try await refreshItems()
            state = .unlocked
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
    }

    /// Unlocks the vault with the provided master password.
    func unlock(password: String) async {
        do {
            try await service.unlock(password: password)
            try await refreshItems()
            state = .unlocked
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
    }

    /// Locks the vault.
    func lock() {
        Task {
            await service.lock()
            items = []
            selectedItemID = nil
            state = .locked
        }
    }

    /// Saves the provided vault item and refreshes the item list.
    func save(_ item: VaultItem) async {
        do {
            try await service.save(item)
            try await refreshItems()
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
    }

    /// Moves the provided item to the trash.
    func trash(_ item: VaultItem) async {
        do {
            try await service.delete(id: item.id)
            try await refreshItems()
            if selectedItemID == item.id {
                selectedItemID = nil
            }
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
    }

    /// Restores the provided item from the trash.
    func restore(_ item: VaultItem) async {
        do {
            try await service.restore(id: item.id)
            try await refreshItems()
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
    }

    /// Permanently deletes the provided item.
    func deletePermanently(_ item: VaultItem) async {
        do {
            try await service.deletePermanently(id: item.id)
            try await refreshItems()
            if selectedItemID == item.id {
                selectedItemID = nil
            }
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
    }

    /// Empties the trash.
    func emptyTrash() async {
        do {
            try await service.emptyTrash()
            try await refreshItems()
        } catch let error as VaultServiceError {
            alertError = error
        } catch {
            alertError = .vaultLocked
        }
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
    func copyToPasteboard(_ value: String?) {
        guard let value, !value.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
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
    /// matching the behavior of the selection following category and search changes.
    private func syncSelection() {
        if let selectedItemID, filteredItems.contains(where: { $0.id == selectedItemID }) {
            return
        }
        selectedItemID = filteredItems.first?.id
    }

    /// Refreshes the decrypted item list from the service.
    private func refreshItems() async throws {
        items = try await service.items()
        syncSelection()
    }
}
