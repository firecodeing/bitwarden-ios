import SwiftUI

/// The main three-column vault view: categories, items, and item details.
struct MainView: View {
    /// The store backing the app.
    @EnvironmentObject var store: VaultStore

    var body: some View {
        NavigationSplitView {
            SidebarView(store: store)
                .navigationTitle(String(localized: "Bitwarden", comment: "Title of the app's main window."))
        } content: {
            ItemListView(store: store)
                .navigationTitle(store.selectedTitle)
                .searchable(
                    text: $store.searchText,
                    placement: .toolbar,
                    prompt: Text(String(localized: "Search", comment: "Prompt for the vault search field.")),
                )
        } detail: {
            detailView
        }
        .toolbar {
            if store.isSignedIn {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await store.sync() }
                    } label: {
                        Label(
                            String(
                                localized: "Sync Vault",
                                comment: "Button to sync the vault with the server.",
                            ),
                            systemImage: "arrow.triangle.2.circlepath",
                        )
                    }
                    .disabled(store.isSyncing)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    ForEach(VaultItemCategory.allCases) { category in
                        Button(category.localizedTitle) {
                            store.beginAddingItem(preferred: category)
                        }
                    }
                } label: {
                    Label(
                        String(localized: "New Item", comment: "Button to add a new vault item."),
                        systemImage: "plus",
                    )
                }
                .buttonStyle(.borderedProminent)
                .fixedSize()
                .disabled(store.selectedSidebarCategory == .trash)
            }
        }
        .sheet(isPresented: $store.isAddingItem) {
            ItemFormSheet(store: store, category: store.newItemCategory)
        }
        .sheet(item: $store.editingItem) { item in
            ItemFormSheet(store: store, item: item)
        }
        .sheet(isPresented: $store.isShowingShortcutsSheet) {
            KeyboardShortcutsView()
        }
        .sheet(item: $store.folderForm) { form in
            FolderFormSheet(store: store, form: form)
        }
        .alert(
            String(localized: "An Error Occurred", comment: "Title for the vault error alert."),
            isPresented: Binding(
                get: { store.alertError != nil },
                set: { presented in
                    if !presented {
                        store.alertError = nil
                    }
                },
            ),
        ) {
            Button(String(localized: "OK", comment: "Button to dismiss the vault error alert."), role: .cancel) {}
        } message: {
            Text(store.alertError?.localizedDescription ?? "")
        }
    }

    /// The detail column of the split view.
    @ViewBuilder
    private var detailView: some View {
        if let item = store.selectedItem {
            ItemDetailView(store: store, item: item)
        } else {
            EmptyStateView(
                title: String(localized: "No Item Selected", comment: "Title for the empty vault detail view."),
                systemImage: "doc.text.magnifyingglass",
                message: String(localized: "Select an item to see its details.", comment: "Description for the empty vault detail view."),
            )
        }
    }
}
