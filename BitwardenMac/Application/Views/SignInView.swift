import SwiftUI

/// The sheet which collects account credentials to sign in to a Bitwarden account.
struct SignInView: View {
    /// Called when sign-in completes, with whether it was successful.
    let onCompletion: (Bool) -> Void

    /// The store backing the app.
    @EnvironmentObject private var store: VaultStore

    /// The email address entered by the user.
    @State private var email = ""

    /// The master password entered by the user.
    @State private var password = ""

    /// Whether a sign-in request is in flight.
    @State private var isSubmitting = false

    /// The localized error message to display, if any.
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(
                String(
                    localized: "Sign in to Bitwarden",
                    comment: "Title for the account sign-in sheet.",
                ),
            )
            .font(.headline)

            Text(
                String(
                    localized: "Sign in with your Bitwarden account to sync your vault across devices.",
                    comment: "Description for the account sign-in sheet.",
                ),
            )
            .font(.callout)
            .foregroundStyle(.secondary)

            TextField(
                String(localized: "Email", comment: "Label for the email field of the sign-in form."),
                text: $email,
            )
            .textContentType(.emailAddress)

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

            HStack {
                Spacer()
                Button {
                    onCompletion(false)
                } label: {
                    Text(String(localized: "Cancel", comment: "Button to cancel the sign-in."))
                }
                .keyboardShortcut(.cancelAction)

                Button(action: submit) {
                    HStack(spacing: 8) {
                        if isSubmitting {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(String(localized: "Sign In", comment: "Button to sign in to an account."))
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(email.isEmpty || password.isEmpty || isSubmitting)
            }
        }
        .padding(20)
    }

    /// Submits the sign-in form.
    private func submit() {
        errorMessage = nil
        store.alertError = nil
        isSubmitting = true
        Task {
            await store.signIn(email: email, password: password)
            isSubmitting = false
            if let error = store.alertError {
                errorMessage = error.localizedDescription
            } else {
                onCompletion(true)
            }
        }
    }
}
