import SwiftUI

/// The root view of the main window, which displays the sidebar navigation and the vault content.
struct RootView: View {
    /// The app state which drives the contents of the view.
    @EnvironmentObject var appState: AppState

    /// The section currently selected in the sidebar.
    @State private var selection: SidebarSection? = .myVault

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                NavigationLink(value: SidebarSection.myVault) {
                    Label(
                        String(localized: "My Vault", comment: "Sidebar navigation item for the vault."),
                        systemImage: "lock.shield",
                    )
                }
                NavigationLink(value: SidebarSection.settings) {
                    Label(
                        String(localized: "Settings", comment: "Sidebar navigation item for app settings."),
                        systemImage: "gearshape",
                    )
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 320)
        } detail: {
            switch selection {
            case .settings:
                SettingsView()
            default:
                vaultContent
            }
        }
    }

    /// The content displayed for the vault section, based on the current vault state.
    private var vaultContent: some View {
        switch appState.vaultState {
        case .locked:
            UnlockView()
        case .unlocked:
            VaultView()
        }
    }
}

/// The sections displayed in the main window's sidebar.
private enum SidebarSection: Hashable {
    /// The user's vault.
    case myVault

    /// App settings.
    case settings
}
