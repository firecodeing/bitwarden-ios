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

/// The editable state of the item form, holding plain-text values before they are encrypted by
/// the vault service.
struct ItemFormState {
    /// The name of the item.
    var name = ""

    /// The notes of the item.
    var notes = ""

    /// Whether the item is a favorite.
    var favorite = false

    /// The username of the login.
    var username: String?

    /// The password of the login.
    var password: String?

    /// The TOTP setup code of the login.
    var totp: String?

    /// The URIs of the login.
    var uris: [String] = []

    /// The cardholder name of the card.
    var cardholderName: String?

    /// The number of the card.
    var cardNumber: String?

    /// The brand of the card.
    var brand: String?

    /// The expiration month of the card.
    var expMonth: String?

    /// The expiration year of the card.
    var expYear: String?

    /// The security code of the card.
    var code: String?

    /// The title of the identity.
    var title: String?

    /// The first name of the identity.
    var firstName: String?

    /// The middle name of the identity.
    var middleName: String?

    /// The last name of the identity.
    var lastName: String?

    /// The company of the identity.
    var company: String?

    /// The email of the identity.
    var email: String?

    /// The phone number of the identity.
    var phone: String?

    /// The street address of the identity.
    var address1: String?

    /// The city of the identity.
    var city: String?

    /// The state of the identity.
    var state: String?

    /// The postal code of the identity.
    var postalCode: String?

    /// The country of the identity.
    var country: String?

    /// The social security number of the identity.
    var ssn: String?

    /// The username of the identity.
    var identityUsername: String?

    /// The passport number of the identity.
    var passportNumber: String?

    /// The license number of the identity.
    var licenseNumber: String?

    /// The identifier of the item, preserved when editing an existing item.
    private var id: String?

    /// The creation date of the item, preserved when editing an existing item.
    private var creationDate = Date()

    /// The deleted date of the item, preserved when editing an existing item.
    private var deletedDate: Date?

    /// The category of the item.
    private var category = VaultItemCategory.login

    /// Initializes the form state from an existing vault item.
    ///
    /// - Parameter item: The item to edit.
    init(item: VaultItem) {
        name = item.name
        notes = item.notes ?? ""
        favorite = item.favorite
        username = item.login?.username
        password = item.login?.password
        totp = item.login?.totp
        uris = item.login?.uris ?? []
        cardholderName = item.card?.cardholderName
        cardNumber = item.card?.number
        brand = item.card?.brand
        expMonth = item.card?.expMonth
        expYear = item.card?.expYear
        code = item.card?.code
        title = item.identity?.title
        firstName = item.identity?.firstName
        middleName = item.identity?.middleName
        lastName = item.identity?.lastName
        company = item.identity?.company
        email = item.identity?.email
        phone = item.identity?.phone
        address1 = item.identity?.address1
        city = item.identity?.city
        state = item.identity?.state
        postalCode = item.identity?.postalCode
        country = item.identity?.country
        ssn = item.identity?.ssn
        identityUsername = item.identity?.username
        passportNumber = item.identity?.passportNumber
        licenseNumber = item.identity?.licenseNumber
        id = item.id
        creationDate = item.creationDate
        deletedDate = item.deletedDate
        category = item.category
    }

    /// Builds a vault item from the form state, ready to be encrypted by the vault service.
    var vaultItem: VaultItem {
        var item = VaultItem(category: category)
        if let id {
            item.id = id
        }
        item.name = name
        item.notes = notes.isEmpty ? nil : notes
        item.favorite = favorite
        item.login = category == .login ? LoginDetails(
            username: username,
            password: password,
            totp: totp,
            uris: uris.filter { !$0.isEmpty },
        ) : nil
        item.card = category == .card ? CardDetails(
            cardholderName: cardholderName,
            brand: brand,
            number: cardNumber,
            expMonth: expMonth,
            expYear: expYear,
            code: code,
        ) : nil
        item.identity = category == .identity ? IdentityDetails(
            title: title,
            firstName: firstName,
            middleName: middleName,
            lastName: lastName,
            company: company,
            email: email,
            phone: phone,
            address1: address1,
            city: city,
            state: state,
            postalCode: postalCode,
            country: country,
            ssn: ssn,
            username: identityUsername,
            passportNumber: passportNumber,
            licenseNumber: licenseNumber,
        ) : nil
        item.deletedDate = deletedDate
        item.creationDate = creationDate
        item.revisionDate = Date()
        return item
    }
}
