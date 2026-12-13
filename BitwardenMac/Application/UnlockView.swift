import SwiftUI

/// The view displayed while the vault is locked, prompting the user to unlock it.
struct UnlockView: View {
    /// The app state which drives the contents of the view.
    @EnvironmentObject var appState: AppState

    /// The master password entered by the user.
    @State private var masterPassword = ""

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.shield")
                .font(.system(size: 48))
                .foregroundStyle(Color.accentColor)
            Text(String(localized: "Vault Locked", comment: "Title of the screen shown while the vault is locked."))
                .font(.title2.bold())
            SecureField(
                String(localized: "Master password", comment: "Field for entering the account's master password."),
                text: $masterPassword,
            )
            .textFieldStyle(.roundedBorder)
            .frame(maxWidth: 300)
            .onSubmit(unlock)
            Button(
                String(localized: "Unlock", comment: "Button to unlock the vault with the master password."),
                action: unlock,
            )
            .keyboardShortcut(.defaultAction)
            .disabled(masterPassword.isEmpty)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Unlocks the vault.
    private func unlock() {
        guard masterPassword.isNotEmpty else { return }
        appState.unlock()
    }
}
