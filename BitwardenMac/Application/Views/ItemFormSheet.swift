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
                        dismiss()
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

    /// The login fields of the form.
    @ViewBuilder
    private var loginFields: some View {
        TextField(
            String(localized: "Username", comment: "Label for a login's username."),
            text: Binding(
                get: { formState.username ?? "" },
                set: { formState.username = $0.isEmpty ? nil : $0 },
            ),
        )
        .textContentType(.username)
        SecureField(
            String(localized: "Password", comment: "Label for a login's password."),
            text: Binding(
                get: { formState.password ?? "" },
                set: { formState.password = $0.isEmpty ? nil : $0 },
            ),
        )
        .textContentType(.newPassword)
        TextField(
            String(localized: "TOTP", comment: "Label for a login's TOTP code."),
            text: Binding(
                get: { formState.totp ?? "" },
                set: { formState.totp = $0.isEmpty ? nil : $0 },
            ),
        )
        ForEach(formState.uris.indices, id: \.self) { index in
            TextField(
                String(localized: "URI", comment: "Label for a login's URI."),
                text: $formState.uris[index],
            )
            .textContentType(.URL)
        }
        Button {
            formState.uris.append("")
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
        optionalTextField(String(localized: "Cardholder Name", comment: "Label for a card's cardholder name."), \.cardholderName)
        optionalSecureTextField(String(localized: "Number", comment: "Label for a card's number."), \.cardNumber)
        optionalTextField(String(localized: "Brand", comment: "Label for a card's brand."), \.brand)
        optionalTextField(String(localized: "Expiration Month", comment: "Label for a card's expiration month."), \.expMonth)
        optionalTextField(String(localized: "Expiration Year", comment: "Label for a card's expiration year."), \.expYear)
        optionalSecureTextField(String(localized: "Security Code", comment: "Label for a card's security code."), \.code)
    }

    /// The identity fields of the form.
    @ViewBuilder
    private var identityFields: some View {
        optionalTextField(String(localized: "Title", comment: "Label for an identity's title."), \.title)
        optionalTextField(String(localized: "First Name", comment: "Label for an identity's first name."), \.firstName)
        optionalTextField(String(localized: "Middle Name", comment: "Label for an identity's middle name."), \.middleName)
        optionalTextField(String(localized: "Last Name", comment: "Label for an identity's last name."), \.lastName)
        optionalTextField(String(localized: "Company", comment: "Label for an identity's company."), \.company)
        optionalTextField(String(localized: "Email", comment: "Label for an identity's email."), \.email)
        optionalTextField(String(localized: "Phone", comment: "Label for an identity's phone number."), \.phone)
        optionalTextField(String(localized: "Address", comment: "Label for an identity's address."), \.address1)
        optionalTextField(String(localized: "City", comment: "Label for an identity's city."), \.city)
        optionalTextField(String(localized: "State", comment: "Label for an identity's state."), \.state)
        optionalTextField(String(localized: "Postal Code", comment: "Label for an identity's postal code."), \.postalCode)
        optionalTextField(String(localized: "Country", comment: "Label for an identity's country."), \.country)
        optionalSecureTextField(String(localized: "Social Security Number", comment: "Label for an identity's social security number."), \.ssn)
        optionalTextField(String(localized: "Username", comment: "Label for an identity's username."), \.identityUsername)
        optionalSecureTextField(String(localized: "Passport Number", comment: "Label for an identity's passport number."), \.passportNumber)
        optionalSecureTextField(String(localized: "License Number", comment: "Label for an identity's license number."), \.licenseNumber)
    }

    /// Adds a text field bound to an optional value in the form state.
    private func optionalTextField(_ title: String, _ keyPath: WritableKeyPath<ItemFormState, String?>) -> some View {
        TextField(
            title,
            text: Binding(
                get: { formState[keyPath: keyPath] ?? "" },
                set: { formState[keyPath: keyPath] = $0.isEmpty ? nil : $0 },
            ),
        )
    }

    /// Adds a secure text field bound to an optional value in the form state.
    private func optionalSecureTextField(_ title: String, _ keyPath: WritableKeyPath<ItemFormState, String?>) -> some View {
        SecureField(
            title,
            text: Binding(
                get: { formState[keyPath: keyPath] ?? "" },
                set: { formState[keyPath: keyPath] = $0.isEmpty ? nil : $0 },
            ),
        )
    }
}
