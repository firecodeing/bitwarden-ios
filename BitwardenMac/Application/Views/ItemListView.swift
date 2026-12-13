import SwiftUI

/// The list of vault items for the selected sidebar category.
struct ItemListView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The categories used to group items when showing all items.
    private let groupedCategories: [VaultItemCategory] = [.login, .card, .identity, .secureNote]

    var body: some View {
        List(selection: $store.selectedItemID) {
            if store.selectedSidebarCategory == .allItems {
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
                ContentUnavailableView(
                    String(localized: "No Items", comment: "Title for the empty vault list."),
                    systemImage: "tray",
                    description: Text(String(localized: "Add an item to get started.", comment: "Description for the empty vault list.")),
                )
            }
        }
        .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 450)
        .toolbar {
            ToolbarItem {
                Picker(
                    String(localized: "Category", comment: "Label for the category filter in the item list toolbar."),
                    selection: $store.selectedSidebarCategory,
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

/// A row representing a vault item in the list.
private struct ItemRow: View {
    /// The item displayed in the row.
    let item: VaultItem

    var body: some View {
        HStack(spacing: 12) {
            CategoryIconView(category: item.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name.isEmpty ? String(localized: "Untitled", comment: "Placeholder for a vault item with no name."))
                    .font(.body.weight(item.favorite ? .semibold : .regular))
                    .lineLimit(1)
                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if item.favorite {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                    .font(.callout)
            }
        }
        .padding(.vertical, 2)
    }
}
