import SwiftUI

/// The entry point for the native macOS Bitwarden app.
@main
struct BitwardenMacApp: App {
    /// The app delegate which handles application-level lifecycle events.
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// The app state which drives the contents of the main window.
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
        }
        .defaultSize(width: 1000, height: 650)
        .commands {
            SidebarCommands()
            CommandMenu("Vault") {
                Button {
                    appState.lock()
                } label: {
                    Text(String(localized: "Lock Vault", comment: "Menu bar command to lock the vault."))
                }
                .keyboardShortcut("l", modifiers: [.command, .control])
                .disabled(appState.vaultState == .locked)
            }
        }
        Settings {
            SettingsView()
        }
    }
}
