import SwiftUI

/// The sheet for creating or renaming a folder.
struct FolderFormSheet: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The form being presented.
    let form: FolderForm

    /// The name entered in the form.
    @State private var name = ""

    /// The environment dismiss action, used to close the sheet.
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                TextField(
                    String(localized: "Name", comment: "Label for a folder's name."),
                    text: $name,
                )
            }
            .formStyle(.grouped)
            .onAppear {
                if case .rename(let folder) = form {
                    name = folder.name
                }
            }

            Divider()

            HStack {
                Spacer()
                Button(role: .cancel) {
                    dismiss()
                } label: {
                    Text(String(localized: "Cancel", comment: "Button to dismiss the folder form."))
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    Task {
                        switch form {
                        case .create:
                            await store.createFolder(named: name)
                        case .rename(let folder):
                            await store.renameFolder(folder, to: name)
                        }
                        if store.alertError == nil {
                            dismiss()
                        }
                    }
                } label: {
                    Text(form.localizedTitle)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.isEmpty)
            }
            .padding()
        }
        .frame(width: 360, height: 160)
    }
}
