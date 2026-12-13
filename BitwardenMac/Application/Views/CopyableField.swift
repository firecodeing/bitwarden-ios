import SwiftUI

/// A labeled field with its value and a copy button.
struct CopyableField: View {
    /// The label of the field.
    let label: String

    /// The value of the field.
    let value: String

    /// Whether the value is sensitive, and should be cleared from the pasteboard after a delay
    /// when clipboard clearing is enabled in settings.
    var sensitive = false

    /// The store backing the app.
    @EnvironmentObject private var store: VaultStore

    var body: some View {
        LabeledContent {
            HStack {
                Text(value)
                    .textSelection(.enabled)
                Button {
                    store.copyValue(value, sensitive: sensitive)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.borderless)
                .help(Text(String(localized: "Copy", comment: "Button to copy a field's value.")))
            }
        } label: {
            Text(label)
        }
    }
}
