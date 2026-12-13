import SwiftUI

/// The view which gates the vault behind the master password.
struct UnlockView: View {
    /// The mode of the view.
    enum Mode {
        /// Setting up a new vault with an email and master password.
        case setUp

        /// Unlocking an existing vault with the master password.
        case unlock
    }

    /// The mode of the view.
    let mode: Mode

    /// The store backing the app.
    @EnvironmentObject var store: VaultStore

    /// The email address entered during setup.
    @State private var email = ""

    /// The master password entered by the user.
    @State private var password = ""

    /// The master password confirmation entered during setup.
    @State private var confirmPassword = ""

    /// The localized error message to display, if any.
    @State private var errorMessage: String?

    /// Whether the account sign-in sheet is presented.
    @State private var isShowingSignIn = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 56))
                .foregroundStyle(Color.accentColor)

            Text(title)
                .font(.title2.weight(.semibold))

            VStack(alignment: .leading, spacing: 12) {
                if mode == .setUp {
                    TextField(
                        String(localized: "Email", comment: "Label for the email field of the setup form."),
                        text: $email,
                    )
                    .textContentType(.emailAddress)
                }
                SecureField(
                    String(localized: "Master Password", comment: "Label for the master password field."),
                    text: $password,
                )
                .onSubmit(submit)
                if mode == .setUp {
                    SecureField(
                        String(localized: "Confirm Master Password", comment: "Label for the master password confirmation field."),
                        text: $confirmPassword,
                    )
                    .onSubmit(submit)

                    Text(String(localized: "This password protects your local vault. It cannot be recovered if forgotten.", comment: "Warning about the master password during setup."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }
            .frame(width: 320)

            Button(action: submit) {
                Text(buttonTitle)
                    .frame(maxWidth: .infinity)
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(width: 320)
            .disabled(password.isEmpty || (mode == .setUp && email.isEmpty))

            if mode == .unlock, store.isBiometricUnlockAvailable, store.isBiometricUnlockEnabled {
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

            if mode == .setUp {
                Button {
                    isShowingSignIn = true
                } label: {
                    Label(
                        String(
                            localized: "Sign in to Bitwarden",
                            comment: "Button to open the account sign-in sheet.",
                        ),
                        systemImage: "person.crop.circle",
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
        .sheet(isPresented: $isShowingSignIn) {
            SignInView { success in
                isShowingSignIn = false
                if success {
                    password = ""
                    confirmPassword = ""
                }
            }
            .frame(width: 380)
        }
    }

    /// The title of the view.
    private var title: String {
        switch mode {
        case .setUp:
            String(localized: "Create Your Vault", comment: "Title for the vault setup screen.")
        case .unlock:
            String(localized: "Unlock Your Vault", comment: "Title for the unlock screen.")
        }
    }

    /// The title of the submit button.
    private var buttonTitle: String {
        switch mode {
        case .setUp:
            String(localized: "Create Vault", comment: "Button to create a new vault.")
        case .unlock:
            String(localized: "Unlock", comment: "Button to unlock the vault.")
        }
    }

    /// Submits the form.
    private func submit() {
        errorMessage = nil
        Task {
            switch mode {
            case .setUp:
                await store.createVault(email: email, password: password, confirmPassword: confirmPassword)
            case .unlock:
                await store.unlock(password: password)
            }
            if let error = store.alertError {
                errorMessage = error.localizedDescription
            }
        }
    }
}
