import SwiftUI

/// A labeled field with its value and a copy button.
struct CopyableField: View {
    /// The label of the field.
    let label: String

    /// The value of the field.
    let value: String

    var body: some View {
        LabeledContent {
            HStack {
                Text(value)
                    .textSelection(.enabled)
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(value, forType: .string)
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
