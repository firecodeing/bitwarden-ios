import SwiftUI

/// The sidebar of the vault, displaying the item categories with their item counts.
struct SidebarView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    var body: some View {
        List(selection: $store.selectedSidebarCategory) {
            Section {
                row(.allItems)
                row(.favorites)
            }

            Section(String(localized: "Categories", comment: "Header for the categories section of the sidebar.")) {
                ForEach([SidebarCategory.logins, .creditCards, .secureNotes, .identities]) { category in
                    row(category)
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
        .tag(category)
    }
}
