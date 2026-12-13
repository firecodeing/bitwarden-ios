import SwiftUI

/// A sheet listing the app's keyboard shortcuts.
struct KeyboardShortcutsView: View {
    /// Dismisses the sheet.
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text(String(localized: "Keyboard Shortcuts", comment: "Title of the keyboard shortcuts sheet."))
                .font(.title2.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            Form {
                Section(String(localized: "General", comment: "Header for the general shortcuts section.")) {
                    shortcutRow(
                        String(localized: "New Item", comment: "Shortcut for adding a new item."),
                        keys: "⌘N",
                    )
                    shortcutRow(
                        String(localized: "Search", comment: "Shortcut for focusing the search field."),
                        keys: "⌘F",
                    )
                    shortcutRow(
                        String(localized: "Edit Item", comment: "Shortcut for editing the selected item."),
                        keys: "⌘E",
                    )
                    shortcutRow(
                        String(localized: "Delete Item", comment: "Shortcut for deleting the selected item."),
                        keys: "⌘⌫",
                    )
                    shortcutRow(
                        String(localized: "Lock Vault", comment: "Shortcut for locking the vault."),
                        keys: "⌘⌃L",
                    )
                }
                Section(String(localized: "Navigation", comment: "Header for the navigation shortcuts section.")) {
                    shortcutRow(
                        String(localized: "Next / Previous Item", comment: "Shortcut for moving between items."),
                        keys: "↑ ↓",
                    )
                    shortcutRow(
                        String(localized: "Switch Category", comment: "Shortcut for switching the sidebar category."),
                        keys: "⌘1–7",
                    )
                }
                Section(String(localized: "Copy", comment: "Header for the copy shortcuts section.")) {
                    shortcutRow(
                        String(localized: "Copy Username", comment: "Shortcut for copying the selected username."),
                        keys: "⌘⇧U",
                    )
                    shortcutRow(
                        String(localized: "Copy Password", comment: "Shortcut for copying the selected password."),
                        keys: "⌘⇧C",
                    )
                }
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button(String(localized: "Done", comment: "Button to close the keyboard shortcuts sheet.")) {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .padding()
            }
        }
        .frame(width: 400, height: 480)
    }

    /// A row describing a single keyboard shortcut.
    ///
    /// - Parameters:
    ///   - name: The localized name of the action.
    ///   - keys: The key combination that triggers the action.
    private func shortcutRow(_ name: String, keys: String) -> some View {
        LabeledContent {
            Text(keys)
                .font(.body.monospaced())
                .foregroundStyle(.secondary)
        } label: {
            Text(name)
        }
    }
}
