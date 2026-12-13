import SwiftUI

/// The list of vault items for the selected sidebar category.
struct ItemListView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The items displayed in the list.
    private var items: [VaultItem] {
        store.filteredItems
    }

    var body: some View {
        List(selection: Binding(
            get: { store.selectedItemID },
            set: { id in
                store.selectedItemID = id
            },
        )) {
            ForEach(items) { item in
                NavigationLink(value: item.id) {
                    ItemRow(item: item)
                }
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
        }
        .listStyle(.inset)
        .overlay {
            if items.isEmpty {
                ContentUnavailableView(
                    String(localized: "No Items", comment: "Title for the empty vault list."),
                    systemImage: "tray",
                    description: Text(String(localized: "Add an item to get started.", comment: "Description for the empty vault list.")),
                )
            }
        }
        .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 450)
        .toolbar {
            ToolbarItemGroup {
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
}

/// A row representing a vault item in the list.
private struct ItemRow: View {
    /// The item displayed in the row.
    let item: VaultItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.category.systemImage)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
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
