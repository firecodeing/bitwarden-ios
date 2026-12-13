import SwiftUI

/// The settings scene, which displays information about the app.
struct SettingsView: View {
    var body: some View {
        Form {
            Section(String(localized: "About", comment: "Header for the about section of the settings window.")) {
                LabeledContent(
                    String(localized: "Version", comment: "Label for the app's version number."),
                    value: versionString,
                )
            }
        }
        .formStyle(.grouped)
        .frame(width: 450, height: 200)
    }

    /// The app's version and build number.
    private var versionString: String {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
        let buildNumber = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
        return "\(shortVersion) (\(buildNumber))"
    }
}
