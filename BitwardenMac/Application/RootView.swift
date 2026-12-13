import SwiftUI

/// The root view of the macOS app, which gates the vault behind the unlock flow.
struct RootView: View {
    /// The store backing the app.
    @EnvironmentObject var store: VaultStore

    var body: some View {
        switch store.state {
        case .settingUp:
            UnlockView(mode: .setUp)
        case .locked:
            UnlockView(mode: .unlock)
        case .unlocked:
            MainView()
        }
    }
}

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
                .navigationTitle(store.selectedSidebarCategory.localizedTitle)
                .searchable(
                    text: $store.searchText,
                    placement: .toolbar,
                    prompt: Text(String(localized: "Search", comment: "Prompt for the vault search field.")),
                )
        } detail: {
            detailView
        }
        .toolbar {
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
            Text(store.alertError.map(errorDescription) ?? "")
        }
    }

    /// The detail column of the split view.
    @ViewBuilder
    private var detailView: some View {
        if let item = store.selectedItem {
            ItemDetailView(store: store, item: item)
        } else {
            ContentUnavailableView(
                String(localized: "No Item Selected", comment: "Title for the empty vault detail view."),
                systemImage: "doc.text.magnifyingglass",
                description: Text(String(localized: "Select an item to see its details.", comment: "Description for the empty vault detail view.")),
            )
        }
    }

    /// A localized description for a vault service error.
    private func errorDescription(_ error: VaultServiceError) -> String {
        switch error {
        case .vaultLocked:
            String(localized: "The vault is locked.", comment: "Message for the vault locked error.")
        case .incorrectPassword:
            String(localized: "The master password is incorrect.", comment: "Message for the incorrect password error.")
        case .emptyPassword:
            String(localized: "A master password is required.", comment: "Message for the empty password error.")
        case .passwordMismatch:
            String(localized: "The passwords do not match.", comment: "Message for the password mismatch error.")
        }
    }
}
