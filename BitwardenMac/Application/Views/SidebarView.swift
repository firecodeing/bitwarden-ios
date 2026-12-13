import SwiftUI

/// The sidebar of the vault, displaying the item categories with their item counts.
struct SidebarView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The selection of the sidebar, mapped to the store's category and folder selection.
    private var selection: Binding<SidebarSelection> {
        Binding(
            get: { store.selectedSidebarItem },
            set: { store.selectedSidebarItem = $0 },
        )
    }

    var body: some View {
        List(selection: selection) {
            Section {
                row(.allItems)
                row(.favorites)
            }

            Section(String(localized: "Categories", comment: "Header for the categories section of the sidebar.")) {
                ForEach([SidebarCategory.logins, .creditCards, .secureNotes, .identities]) { category in
                    row(category)
                }
            }

            if !store.folders.isEmpty {
                Section {
                    ForEach(store.folders) { folder in
                        folderRow(folder)
                    }
                } header: {
                    HStack {
                        Text(String(localized: "Folders", comment: "Header for the folders section of the sidebar."))
                        Spacer()
                        Button {
                            store.folderForm = .create
                        } label: {
                            Image(systemName: "plus")
                        }
                        .buttonStyle(.borderless)
                        .help(Text(String(localized: "New Folder", comment: "Button to add a new folder.")))
                    }
                }
            }

            Section(String(localized: "Other", comment: "Header for the archive section of the sidebar.")) {
                row(.trash)
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 320)
    }

    /// A sidebar row for the provided category.
    ///
    /// - Parameter category: The category to display.
    private func row(_ category: SidebarCategory) -> some View {
        HStack {
            Label {
                Text(category.localizedTitle)
                Spacer()
                Text("\(store.itemCounts[category, default: 0])")
                    .foregroundStyle(.secondary)
                    .font(.callout.monospacedDigit())
            } icon: {
                Image(systemName: category.systemImage)
                    .foregroundStyle(Color.accentColor)
            }
        }
        .tag(SidebarSelection.category(category))
    }

    /// A sidebar row for the provided folder.
    ///
    /// - Parameter folder: The folder to display.
    private func folderRow(_ folder: VaultFolder) -> some View {
        HStack {
            Label {
                Text(folder.name)
                Spacer()
                Text("\(store.folderItemCounts[folder.id, default: 0])")
                    .foregroundStyle(.secondary)
                    .font(.callout.monospacedDigit())
            } icon: {
                Image(systemName: "folder")
                    .foregroundStyle(Color.accentColor)
            }
        }
        .tag(SidebarSelection.folder(folder.id))
        .contextMenu {
            Button(String(localized: "Rename", comment: "Button to rename a folder.")) {
                store.folderForm = .rename(folder)
            }
            Button(
                String(localized: "Delete", comment: "Button to delete a folder."),
                role: .destructive,
            ) {
                Task { await store.deleteFolder(folder) }
            }
        }
    }
}
