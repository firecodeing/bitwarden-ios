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

    /// The self-hosted server URL entered by the user, if any.
    @State private var serverURLText = ""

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
                String(
                    localized: "Server URL",
                    comment: "Label for the optional self-hosted server URL field of the sign-in form.",
                ),
                text: $serverURLText,
            )
            .textContentType(.URL)

            Text(
                String(
                    localized: "Leave empty to use the official Bitwarden server (bitwarden.com).",
                    comment: "Description for the optional self-hosted server URL field of the sign-in form.",
                ),
            )
            .font(.caption)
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
        guard let serverURL = parsedServerURL() else { return }
        isSubmitting = true
        Task {
            await store.signIn(email: email, password: password, serverURL: serverURL)
            isSubmitting = false
            if let error = store.alertError {
                errorMessage = error.localizedDescription
            } else {
                onCompletion(true)
            }
        }
    }

    /// Parses the optional self-hosted server URL entered by the user.
    ///
    /// - Returns: The parsed URL, or `nil` when the field is empty or invalid. An error message
    ///   is displayed when the entered value is invalid.
    private func parsedServerURL() -> URL? {
        let text = serverURLText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let lowercaseText = text.lowercased()
        let urlString = lowercaseText.hasPrefix("http://") || lowercaseText.hasPrefix("https://")
            ? text
            : "https://\(text)"
        guard let components = URLComponents(string: urlString),
              let scheme = components.scheme,
              scheme == "http" || scheme == "https",
              let host = components.host,
              !host.isEmpty,
              let url = components.url
        else {
            errorMessage = String(
                localized: "The server URL is not a valid URL.",
                comment: "Error message for an invalid self-hosted server URL in the sign-in form.",
            )
            return nil
        }
        return url
    }
}
