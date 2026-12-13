import SwiftUI

/// The list of vault items for the selected sidebar category.
struct ItemListView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The categories used to group items when showing all items.
    private let groupedCategories: [VaultItemCategory] = [.login, .card, .identity, .secureNote]

    /// The category filter of the toolbar, which deselects the folder when changed.
    private var categoryFilter: Binding<SidebarCategory> {
        Binding(
            get: { store.selectedFolderID == nil ? store.selectedSidebarCategory : .allItems },
            set: { store.selectedSidebarItem = .category($0) },
        )
    }

    var body: some View {
        List(selection: $store.selectedItemID) {
            if store.selectedFolderID == nil, store.selectedSidebarCategory == .allItems {
                ForEach(groupedCategories) { category in
                    itemSection(category.localizedTitle, items: items(in: category))
                }
            } else {
                itemSection(nil, items: store.filteredItems)
            }
        }
        .listStyle(.inset)
        .overlay {
            if store.filteredItems.isEmpty {
                EmptyStateView(
                    title: String(localized: "No Items", comment: "Title for the empty vault list."),
                    systemImage: "tray",
                    message: String(localized: "Add an item to get started.", comment: "Description for the empty vault list."),
                )
            }
        }
        .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 450)
        .toolbar {
            ToolbarItem {
                Picker(
                    String(localized: "Category", comment: "Label for the category filter in the item list toolbar."),
                    selection: categoryFilter,
                ) {
                    Text(String(localized: "All Categories", comment: "Option to show all item categories."))
                        .tag(SidebarCategory.allItems)
                    ForEach([SidebarCategory.logins, .creditCards, .secureNotes, .identities]) { category in
                        Text(category.localizedTitle).tag(category)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            ToolbarItem {
                Button {
                    store.isAddingItem = true
                } label: {
                    Image(systemName: "plus")
                }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(store.selectedSidebarCategory == .trash)
                .help(Text(String(localized: "New Item", comment: "Button to add a new vault item.")))
            }
        }
    }

    /// A section of items, optionally grouped under the provided header.
    ///
    /// - Parameters:
    ///   - header: The localized header for the section, if any.
    ///   - items: The items to display in the section.
    private func itemSection(_ header: String?, items: [VaultItem]) -> some View {
        Section {
            ForEach(items) { item in
                ItemRow(item: item)
                    .tag(item.id)
                    .contextMenu {
                        if item.deletedDate == nil {
                            Button(String(localized: "Edit", comment: "Button to edit a vault item.")) {
                                store.editingItem = item
                            }
                            Button(String(localized: "Move to Trash", comment: "Button to move a vault item to the trash.")) {
                                Task { await store.trash(item) }
                            }
                        } else {
                            Button(String(localized: "Restore", comment: "Button to restore a vault item from the trash.")) {
                                Task { await store.restore(item) }
                            }
                            Button(
                                String(localized: "Delete Permanently", comment: "Button to permanently delete a vault item."),
                                role: .destructive,
                            ) {
                                Task { await store.deletePermanently(item) }
                            }
                        }
                    }
            }
        } header: {
            if let header {
                Text(header)
            }
        }
    }

    /// The items in the provided category matching the current search text.
    ///
    /// - Parameter category: The category to filter by.
    private func items(in category: VaultItemCategory) -> [VaultItem] {
        store.filteredItems.filter { $0.category == category }
    }
}
