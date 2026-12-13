import SwiftUI

/// The sidebar of the vault, displaying the item categories with their item counts.
struct SidebarView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    var body: some View {
        List(selection: $store.selectedSidebarCategory) {
            Section {
                ForEach(SidebarCategory.mainCategories) { category in
                    NavigationLink(value: category) {
                        Label {
                            HStack {
                                Text(category.localizedTitle)
                                Spacer()
                                Text("\(store.itemCounts[category, default: 0])")
                                    .foregroundStyle(.secondary)
                                    .font(.callout.monospacedDigit())
                            }
                        } icon: {
                            Image(systemName: category.systemImage)
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .tag(category)
                }
            } header: {
                Text(String(localized: "Categories", comment: "Header for the categories section of the sidebar."))
            }

            Section {
                NavigationLink(value: SidebarCategory.trash) {
                    Label {
                        HStack {
                            Text(SidebarCategory.trash.localizedTitle)
                            Spacer()
                            Text("\(store.itemCounts[SidebarCategory.trash, default: 0])")
                                .foregroundStyle(.secondary)
                                .font(.callout.monospacedDigit())
                        }
                    } icon: {
                        Image(systemName: SidebarCategory.trash.systemImage)
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .tag(SidebarCategory.trash)
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 320)
    }
}
