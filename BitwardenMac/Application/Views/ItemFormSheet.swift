import SwiftUI

/// The sheet for creating or editing a vault item.
struct ItemFormSheet: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The form state being edited.
    @State private var formState: ItemFormState

    /// The category displayed in the form, fixed while the sheet is open.
    let category: VaultItemCategory

    /// Whether the form creates a new item.
    private let isNewItem: Bool

    /// The environment dismiss action, used to close the sheet.
    @Environment(\.dismiss) private var dismiss

    /// Creates a sheet for editing an existing item.
    ///
    /// - Parameters:
    ///   - store: The store backing the view.
    ///   - item: The item to edit.
    init(store: VaultStore, item: VaultItem) {
        self.store = store
        category = item.category
        isNewItem = false
        _formState = State(initialValue: ItemFormState(item: item))
    }

    /// Creates a sheet for a new item of the provided category.
    ///
    /// - Parameters:
    ///   - store: The store backing the view.
    ///   - category: The category of the new item.
    init(store: VaultStore, category: VaultItemCategory) {
        self.store = store
        self.category = category
        isNewItem = true
        _formState = State(initialValue: ItemFormState(item: VaultItem(category: category)))
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    TextField(
                        String(localized: "Name", comment: "Label for a vault item's name."),
                        text: $formState.name,
                    )
                    folderPicker
                    if category == .login {
                        loginFields
                    } else if category == .card {
                        cardFields
                    } else if category == .identity {
                        identityFields
                    }
                }

                Section(String(localized: "Notes", comment: "Header for the notes section of a vault item.")) {
                    TextEditor(text: $formState.notes)
                        .frame(minHeight: 80)
                }

                Section {
                    Toggle(String(localized: "Favorite", comment: "Toggle for a vault item's favorite status."), isOn: $formState.favorite)
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()
                Button(role: .cancel) {
                    dismiss()
                } label: {
                    Text(String(localized: "Cancel", comment: "Button to dismiss the item form."))
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    Task {
                        await store.save(formState.vaultItem)
                        if store.alertError == nil {
                            dismiss()
                        }
                    }
                } label: {
                    Text(isNewItem
                        ? String(localized: "Add Item", comment: "Button to add a new vault item.")
                        : String(localized: "Save", comment: "Button to save changes to a vault item."))
                }
                .keyboardShortcut(.defaultAction)
                .disabled(formState.name.isEmpty)
            }
            .padding()
        }
        .frame(width: 480, height: 520)
    }

    /// The picker for the folder containing the item.
    private var folderPicker: some View {
        Picker(
            String(localized: "Folder", comment: "Label for a vault item's folder."),
            selection: $formState.folderId,
        ) {
            Text(String(localized: "No Folder", comment: "Option for a vault item not in any folder."))
                .tag(String?.none)
            ForEach(store.folders) { folder in
                Text(folder.name).tag(String?.some(folder.id))
            }
        }
    }

    /// The login fields of the form.
    @ViewBuilder
    private var loginFields: some View {
        TextField(
            String(localized: "Username", comment: "Label for a login's username."),
            text: binding(\.login.username),
        )
        .textContentType(.username)
        SecureField(
            String(localized: "Password", comment: "Label for a login's password."),
            text: binding(\.login.password),
        )
        .textContentType(.newPassword)
        TextField(
            String(localized: "TOTP", comment: "Label for a login's TOTP code."),
            text: binding(\.login.totp),
        )
        ForEach(formState.login.uris.indices, id: \.self) { index in
            TextField(
                String(localized: "URI", comment: "Label for a login's URI."),
                text: $formState.login.uris[index],
            )
            .textContentType(.URL)
        }
        Button {
            formState.login.uris.append("")
        } label: {
            Label(
                String(localized: "Add URI", comment: "Button to add a URI to a login."),
                systemImage: "plus",
            )
        }
        .buttonStyle(.borderless)
    }

    /// The card fields of the form.
    @ViewBuilder
    private var cardFields: some View {
        optionalTextField(String(localized: "Cardholder Name", comment: "Label for a card's cardholder name."), \.card.cardholderName)
        optionalSecureTextField(String(localized: "Number", comment: "Label for a card's number."), \.card.number)
        optionalTextField(String(localized: "Brand", comment: "Label for a card's brand."), \.card.brand)
        optionalTextField(String(localized: "Expiration Month", comment: "Label for a card's expiration month."), \.card.expMonth)
        optionalTextField(String(localized: "Expiration Year", comment: "Label for a card's expiration year."), \.card.expYear)
        optionalSecureTextField(String(localized: "Security Code", comment: "Label for a card's security code."), \.card.code)
    }

    /// The identity fields of the form.
    @ViewBuilder
    private var identityFields: some View {
        optionalTextField(String(localized: "Title", comment: "Label for an identity's title."), \.identity.title)
        optionalTextField(String(localized: "First Name", comment: "Label for an identity's first name."), \.identity.firstName)
        optionalTextField(String(localized: "Middle Name", comment: "Label for an identity's middle name."), \.identity.middleName)
        optionalTextField(String(localized: "Last Name", comment: "Label for an identity's last name."), \.identity.lastName)
        optionalTextField(String(localized: "Company", comment: "Label for an identity's company."), \.identity.company)
        optionalTextField(String(localized: "Email", comment: "Label for an identity's email."), \.identity.email)
        optionalTextField(String(localized: "Phone", comment: "Label for an identity's phone number."), \.identity.phone)
        optionalTextField(String(localized: "Address", comment: "Label for an identity's address."), \.identity.address1)
        optionalTextField(String(localized: "City", comment: "Label for an identity's city."), \.identity.city)
        optionalTextField(String(localized: "State", comment: "Label for an identity's state."), \.identity.state)
        optionalTextField(String(localized: "Postal Code", comment: "Label for an identity's postal code."), \.identity.postalCode)
        optionalTextField(String(localized: "Country", comment: "Label for an identity's country."), \.identity.country)
        optionalSecureTextField(String(localized: "Social Security Number", comment: "Label for an identity's social security number."), \.identity.ssn)
        optionalTextField(String(localized: "Username", comment: "Label for an identity's username."), \.identity.username)
        optionalSecureTextField(String(localized: "Passport Number", comment: "Label for an identity's passport number."), \.identity.passportNumber)
        optionalSecureTextField(String(localized: "License Number", comment: "Label for an identity's license number."), \.identity.licenseNumber)
    }

    /// Creates a text binding for the provided optional string path in the form state, mapping
    /// empty text back to `nil`.
    ///
    /// - Parameter keyPath: The path of the value in the form state.
    private func binding(_ keyPath: WritableKeyPath<ItemFormState, String?>) -> Binding<String> {
        Binding(
            get: { formState[keyPath: keyPath] ?? "" },
            set: { formState[keyPath: keyPath] = $0.isEmpty ? nil : $0 },
        )
    }

    /// Adds a text field bound to an optional value in the form state.
    private func optionalTextField(_ title: String, _ keyPath: WritableKeyPath<ItemFormState, String?>) -> some View {
        TextField(title, text: binding(keyPath))
    }

    /// Adds a secure text field bound to an optional value in the form state.
    private func optionalSecureTextField(_ title: String, _ keyPath: WritableKeyPath<ItemFormState, String?>) -> some View {
        SecureField(title, text: binding(keyPath))
    }
}
