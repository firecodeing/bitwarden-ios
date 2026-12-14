import SwiftUI

/// The view which gates the vault behind the master password.
struct UnlockView: View {
    /// The store backing the app.
    @EnvironmentObject var store: VaultStore

    /// The master password entered by the user.
    @State private var password = ""

    /// The localized error message to display, if any.
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 56))
                .foregroundStyle(Color.accentColor)

            Text(
                String(
                    localized: "Unlock Your Vault",
                    comment: "Title for the unlock screen.",
                ),
            )
            .font(.title2.weight(.semibold))

            VStack(alignment: .leading, spacing: 12) {
                SecureField(
                    String(localized: "Master Password", comment: "Label for the master password field."),
                    text: $password,
                )
                .onSubmit(submit)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }
            .frame(width: 320)

            Button(action: submit) {
                Text(
                    String(localized: "Unlock", comment: "Button to unlock the vault."),
                )
                .frame(maxWidth: .infinity)
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(width: 320)
            .disabled(password.isEmpty)

            if store.isBiometricUnlockAvailable, store.isBiometricUnlockEnabled {
                Button {
                    errorMessage = nil
                    Task {
                        await store.unlockWithBiometrics()
                        if let error = store.alertError {
                            errorMessage = error.localizedDescription
                        }
                    }
                } label: {
                    Label(
                        String(localized: "Unlock with Touch ID", comment: "Button to unlock the vault with biometrics."),
                        systemImage: "touchid",
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .frame(width: 320)
            }

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    /// Submits the form.
    private func submit() {
        errorMessage = nil
        Task {
            await store.unlock(password: password)
            if let error = store.alertError {
                errorMessage = error.localizedDescription
            }
        }
    }
}
