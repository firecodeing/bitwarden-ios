import SwiftUI

/// The entry point for the native macOS Bitwarden app.
@main
struct BitwardenMacApp: App {
    /// The app delegate which handles application-level lifecycle events.
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// The store which drives the contents of the main window.
    @StateObject private var store = VaultStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 940, minHeight: 560)
        }
        .defaultSize(width: 1080, height: 680)
        .commands {
            CommandGroup(before: .appInfo) {
                Button {
                    store.focusSearch()
                } label: {
                    Text(String(localized: "Search", comment: "Menu bar command to focus the search field."))
                }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(store.state != .unlocked)
            }
            SidebarCommands()
            CommandGroup(replacing: .newItem) {
                Button {
                    store.beginAddingItem()
                } label: {
                    Text(String(localized: "New Item", comment: "Menu bar command to add a new vault item."))
                }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(store.state != .unlocked)
            }
            CommandGroup(after: .help) {
                Button {
                    store.isShowingShortcutsSheet = true
                } label: {
                    Text(String(localized: "Keyboard Shortcuts", comment: "Menu bar command to open the keyboard shortcuts sheet."))
                }
                .keyboardShortcut("/", modifiers: .command)
                .disabled(store.state != .unlocked)
            }
            CommandMenu(String(localized: "Vault", comment: "Title of the vault menu in the menu bar.")) {
                Button {
                    store.lock()
                } label: {
                    Text(String(localized: "Lock Vault", comment: "Menu bar command to lock the vault."))
                }
                .keyboardShortcut("l", modifiers: [.command, .control])
                .disabled(store.state != .unlocked)

                Divider()

                categoryCommands

                Divider()

                Divider()

                Button {
                    store.editSelectedItem()
                } label: {
                    Text(String(localized: "Edit Item", comment: "Menu bar command to edit the selected item."))
                }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(store.selectedItem == nil)

                Button {
                    store.trashSelectedItem()
                } label: {
                    Text(String(localized: "Delete", comment: "Menu bar command to delete the selected item."))
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(store.selectedItem == nil)

                Divider()

                Button {
                    store.copyValue(store.selectedUsername)
                } label: {
                    Text(String(localized: "Copy Username", comment: "Menu bar command to copy the selected login's username."))
                }
                .keyboardShortcut("u", modifiers: [.command, .shift])
                .disabled(store.selectedUsername == nil)

                Button {
                    store.copyValue(store.selectedPassword, sensitive: true)
                } label: {
                    Text(String(localized: "Copy Password", comment: "Menu bar command to copy the selected login's password."))
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(store.selectedPassword == nil)
            }
        }
        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }

    /// The commands for switching the sidebar category with the number keys.
    @ViewBuilder
    private var categoryCommands: some View {
        ForEach(Array(SidebarCategory.allCases.enumerated()), id: \.element.id) { index, category in
            Button {
                if store.state == .unlocked {
                    store.selectedSidebarItem = .category(category)
                }
            } label: {
                Text(category.localizedTitle)
            }
            .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
        }
    }
}
