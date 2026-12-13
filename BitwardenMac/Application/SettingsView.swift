import SwiftUI

/// The settings scene, which displays security options and information about the app.
struct SettingsView: View {
    /// The store backing the app.
    @EnvironmentObject private var store: VaultStore

    /// The interval of inactivity after which the vault is locked automatically.
    @State private var autoLockTimeout: AutoLockTimeout = .fiveMinutes

    /// Whether sensitive clipboard values are cleared after a delay.
    @State private var isClipboardClearEnabled = true

    /// Whether biometric unlock is available on this device.
    @State private var isBiometricUnlockAvailable = false

    /// Whether a biometric-protected copy of the user key has been stored.
    @State private var isBiometricUnlockEnabled = false

    /// Whether the biometric unlock setup sheet is presented.
    @State private var isPresentingBiometricsSetup = false

    /// Whether the sign-out confirmation is presented.
    @State private var isPresentingSignOutConfirmation = false

    var body: some View {
        Form {
            Section(String(localized: "Security", comment: "Header for the security section of the settings window.")) {
                Picker(
                    String(localized: "Lock vault after inactivity", comment: "Label for the auto-lock timeout picker."),
                    selection: $autoLockTimeout,
                ) {
                    ForEach(AutoLockTimeout.allCases, id: \.self) { timeout in
                        Text(timeout.localizedTitle).tag(timeout)
                    }
                }
                .onChange(of: autoLockTimeout) { newValue in
                    store.autoLockTimeout = newValue
                }

                Toggle(
                    String(
                        localized: "Clear sensitive values from the clipboard after 30 seconds",
                        comment: "Label for the clipboard clearing setting.",
                    ),
                    isOn: $isClipboardClearEnabled,
                )
                .onChange(of: isClipboardClearEnabled) { newValue in
                    store.isClipboardClearEnabled = newValue
                }

                if isBiometricUnlockAvailable {
                    if isBiometricUnlockEnabled {
                        Button {
                            store.disableBiometricUnlock()
                            isBiometricUnlockEnabled = store.isBiometricUnlockEnabled
                        } label: {
                            Text(
                                String(
                                    localized: "Disable Touch ID Unlock",
                                    comment: "Button to disable biometric unlock.",
                                ),
                            )
                        }
                    } else {
                        Button {
                            isPresentingBiometricsSetup = true
                        } label: {
                            Text(
                                String(
                                    localized: "Enable Touch ID Unlock",
                                    comment: "Button to enable biometric unlock.",
                                ),
                            )
                        }
                    }
                }
            }

            if store.isSignedIn {
                Section(String(localized: "Account", comment: "Header for the account section of the settings window.")) {
                    LabeledContent(
                        String(
                            localized: "Signed in as",
                            comment: "Label for the email of the signed-in account.",
                        ),
                        value: store.accountEmail ?? "",
                    )

                    LabeledContent(
                        String(
                            localized: "Server",
                            comment: "Label for the server the signed-in account uses.",
                        ),
                        value: store.serverHost,
                    )

                    Button {
                        Task { await store.sync() }
                    } label: {
                        HStack(spacing: 8) {
                            if store.isSyncing {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text(
                                String(
                                    localized: "Sync Now",
                                    comment: "Button to sync the vault with the server.",
                                ),
                            )
                        }
                    }
                    .disabled(store.isSyncing)

                    Button(role: .destructive) {
                        isPresentingSignOutConfirmation = true
                    } label: {
                        Text(
                            String(
                                localized: "Sign Out",
                                comment: "Button to sign out of the account.",
                            ),
                        )
                    }
                }
            }

            Section(String(localized: "About", comment: "Header for the about section of the settings window.")) {
                LabeledContent(
                    String(localized: "Version", comment: "Label for the app's version number."),
                    value: versionString,
                )
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .onAppear(perform: reload)
        .sheet(isPresented: $isPresentingBiometricsSetup) {
            BiometricsSetupView { success in
                isPresentingBiometricsSetup = false
                if success {
                    isBiometricUnlockEnabled = store.isBiometricUnlockEnabled
                }
            }
            .frame(width: 360)
        }
        .confirmationDialog(
            String(
                localized: "Sign Out?",
                comment: "Title for the sign-out confirmation dialog.",
            ),
            isPresented: $isPresentingSignOutConfirmation,
            titleVisibility: .visible,
        ) {
            Button(
                String(
                    localized: "Sign Out",
                    comment: "Button to confirm signing out of the account.",
                ),
                role: .destructive,
            ) {
                Task { await store.signOut() }
            }
            Button(
                String(localized: "Cancel", comment: "Button to cancel the sign-out confirmation."),
                role: .cancel,
            ) {}
        } message: {
            Text(
                String(
                    localized: "Signing out removes your account's data from this device.",
                    comment: "Message for the sign-out confirmation dialog.",
                ),
            )
        }
    }

    /// The app's version and build number.
    private var versionString: String {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
        let buildNumber = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
        return "\(shortVersion) (\(buildNumber))"
    }

    /// Reloads the current settings into the view's state.
    private func reload() {
        autoLockTimeout = store.autoLockTimeout
        isClipboardClearEnabled = store.isClipboardClearEnabled
        isBiometricUnlockAvailable = store.isBiometricUnlockAvailable
        isBiometricUnlockEnabled = store.isBiometricUnlockEnabled
    }
}

/// The sheet which collects the master password to enable biometric unlock.
private struct BiometricsSetupView: View {
    /// Called when the setup completes, with whether it was successful.
    let onCompletion: (Bool) -> Void

    /// The master password entered by the user.
    @State private var password = ""

    /// The localized error message to display, if any.
    @State private var errorMessage: String?

    /// The store backing the app.
    @EnvironmentObject private var store: VaultStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(
                String(
                    localized: "Enable Touch ID Unlock",
                    comment: "Title for the biometric unlock setup sheet.",
                ),
            )
            .font(.headline)

            Text(
                String(
                    localized: "Enter your master password to store a copy of your vault key protected by Touch ID.",
                    comment: "Description for the biometric unlock setup sheet.",
                ),
            )
            .font(.callout)
            .foregroundStyle(.secondary)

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
                    Text(String(localized: "Cancel", comment: "Button to cancel the biometric unlock setup."))
                }
                .keyboardShortcut(.cancelAction)

                Button(action: submit) {
                    Text(String(localized: "Enable", comment: "Button to enable biometric unlock."))
                }
                .keyboardShortcut(.defaultAction)
                .disabled(password.isEmpty)
            }
        }
        .padding(20)
    }

    /// Submits the form, enabling biometric unlock with the entered master password.
    private func submit() {
        errorMessage = nil
        Task {
            let success = await store.enableBiometricUnlock(password: password)
            if !success, let error = store.alertError {
                errorMessage = error.localizedDescription
            } else {
                onCompletion(success)
            }
        }
    }
}
