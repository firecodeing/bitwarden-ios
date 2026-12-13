import SwiftUI

/// The detail view of the selected vault item.
struct ItemDetailView: View {
    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The item to display.
    let item: VaultItem

    /// Whether the passwords and card numbers are revealed in the view.
    @State private var isSensitiveVisible = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if let strength = passwordWarning {
                warningBanner(strength)
            }
            Form {
                itemFields
                if let notes = item.notes, !notes.isEmpty {
                    Section(String(localized: "Notes", comment: "Header for the notes section of a vault item.")) {
                        Text(notes)
                            .textSelection(.enabled)
                    }
                }
                Section(String(localized: "Item Details", comment: "Header for the metadata section of a vault item.")) {
                    LabeledContent(String(localized: "Created", comment: "Label for a vault item's creation date.")) {
                        Text(item.creationDate, style: .date)
                    }
                    LabeledContent(String(localized: "Updated", comment: "Label for a vault item's revision date.")) {
                        Text(item.revisionDate, style: .date)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle(item.name)
        .toolbar {
            ToolbarItemGroup {
                if item.category == .login {
                    Button {
                        store.copyValue(item.login?.username)
                    } label: {
                        Image(systemName: "person.crop.rectangle")
                    }
                    .keyboardShortcut("u", modifiers: [.command, .shift])
                    .help(Text(String(localized: "Copy Username", comment: "Button to copy a login's username.")))

                    Button {
                        store.copyValue(item.login?.password, sensitive: true)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                    .help(Text(String(localized: "Copy Password", comment: "Button to copy a login's password.")))
                }
                if item.deletedDate == nil {
                    Button {
                        store.editingItem = item
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .help(Text(String(localized: "Edit Item", comment: "Button to edit a vault item.")))

                    Button(role: .destructive) {
                        Task { await store.trash(item) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .help(Text(String(localized: "Move to Trash", comment: "Button to move a vault item to the trash.")))
                } else {
                    Button {
                        Task { await store.restore(item) }
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .help(Text(String(localized: "Restore", comment: "Button to restore a vault item from the trash.")))

                    Button(role: .destructive) {
                        Task { await store.deletePermanently(item) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .help(Text(String(localized: "Delete Permanently", comment: "Button to permanently delete a vault item.")))
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if hasSensitiveFields {
                Toggle(isOn: $isSensitiveVisible) {
                    Label(
                        String(localized: "Show Hidden Fields", comment: "Toggle to reveal hidden fields in a vault item."),
                        systemImage: isSensitiveVisible ? "eye.slash" : "eye",
                    )
                }
                .padding(8)
            }
        }
        .onAppear {
            isSensitiveVisible = false
        }
    }

    /// The strength of the item's password when it is weak enough to warn about, if any.
    private var passwordWarning: PasswordStrength? {
        guard item.category == .login, let password = item.login?.password, !password.isEmpty else {
            return nil
        }
        let strength = PasswordStrength(password: password)
        return strength == .weak || strength == .fair ? strength : nil
    }

    /// A banner warning about the strength of the item's password.
    ///
    /// - Parameter strength: The strength that triggered the warning.
    private func warningBanner(_ strength: PasswordStrength) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(strength.color)
            VStack(alignment: .leading, spacing: 1) {
                Text(String(localized: "Weak Password", comment: "Title of the weak password warning banner."))
                    .font(.callout.weight(.semibold))
                Text(String(localized: "Consider updating this password to keep the account safe.", comment: "Message of the weak password warning banner."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(strength.color.opacity(0.1))
    }

    /// The header showing the item's icon, name, and subtitle.
    private var header: some View {
        HStack(spacing: 14) {
            CategoryIconView(category: item.category, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            favoriteButton
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    /// A button toggling the item's favorite status.
    private var favoriteButton: some View {
        Button {
            var updated = item
            updated.favorite.toggle()
            Task { await store.save(updated) }
        } label: {
            Image(systemName: item.favorite ? "star.fill" : "star")
                .foregroundStyle(item.favorite ? Color.yellow : Color.secondary)
                .font(.title3)
        }
        .buttonStyle(.plain)
        .help(Text(item.favorite
                ? String(localized: "Remove Favorite", comment: "Button to remove an item from favorites.")
                : String(localized: "Add Favorite", comment: "Button to add an item to favorites.")))
    }

    /// The name, favorite, and category-specific fields of the item.
    @ViewBuilder
    private var itemFields: some View {
        Section {
            LabeledContent(String(localized: "Name", comment: "Label for a vault item's name.")) {
                Text(item.name)
                    .textSelection(.enabled)
            }
            if item.favorite {
                LabeledContent {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                } label: {
                    Text(String(localized: "Favorite", comment: "Label for a vault item's favorite status."))
                }
            }
            itemDetailsSection
        }
    }

    /// Whether the item has fields hidden by the reveal toggle.
    private var hasSensitiveFields: Bool {
        switch item.category {
        case .login:
            item.login?.password?.isEmpty == false
        case .card:
            item.card?.number?.isEmpty == false || item.card?.code?.isEmpty == false
        case .identity:
            item.identity?.ssn?.isEmpty == false
        case .secureNote:
            false
        }
    }

    /// The category-specific section of the detail view.
    @ViewBuilder
    private var itemDetailsSection: some View {
        switch item.category {
        case .login:
            loginDetails
        case .card:
            cardDetails
        case .identity:
            identityDetails
        case .secureNote:
            EmptyView()
        }
    }

    /// The login details of the item.
    @ViewBuilder
    private var loginDetails: some View {
        if let login = item.login {
            Section(String(localized: "Login", comment: "Header for the login section of a vault item.")) {
                if let username = login.username, !username.isEmpty {
                    CopyableField(label: String(localized: "Username", comment: "Label for a login's username."), value: username)
                }
                if let password = login.password, !password.isEmpty {
                    LabeledContent(String(localized: "Password", comment: "Label for a login's password.")) {
                        if isSensitiveVisible {
                            Text(password)
                                .textSelection(.enabled)
                                .font(.body.monospaced())
                        } else {
                            Text("••••••••••••")
                        }
                    }
                    if isSensitiveVisible {
                        passwordStrengthRow(PasswordStrength(password: login.password))
                    }
                }
                if let totp = login.totp, !totp.isEmpty {
                    CopyableField(
                        label: String(localized: "TOTP", comment: "Label for a login's TOTP code."),
                        value: totp,
                        sensitive: true,
                    )
                }
                ForEach(login.uris, id: \.self) { uri in
                    uriField(uri)
                }
            }
        }
    }

    /// The card details of the item.
    @ViewBuilder
    private var cardDetails: some View {
        if let card = item.card {
            Section(String(localized: "Card", comment: "Header for the card section of a vault item.")) {
                if let cardholderName = card.cardholderName, !cardholderName.isEmpty {
                    CopyableField(label: String(localized: "Cardholder Name", comment: "Label for a card's cardholder name."), value: cardholderName)
                }
                if let number = card.number, !number.isEmpty {
                    LabeledContent(String(localized: "Number", comment: "Label for a card's number.")) {
                        if isSensitiveVisible {
                            Text(number)
                                .textSelection(.enabled)
                                .font(.body.monospaced())
                        } else {
                            Text("•••• •••• •••• " + String(number.suffix(4)))
                        }
                    }
                }
                if let brand = card.brand, !brand.isEmpty {
                    LabeledContent(String(localized: "Brand", comment: "Label for a card's brand.")) {
                        Text(brand)
                    }
                }
                if let expMonth = card.expMonth, !expMonth.isEmpty, let expYear = card.expYear, !expYear.isEmpty {
                    LabeledContent(String(localized: "Expiration", comment: "Label for a card's expiration date.")) {
                        Text("\(expMonth)/\(expYear)")
                    }
                }
                if let code = card.code, !code.isEmpty {
                    LabeledContent(String(localized: "Security Code", comment: "Label for a card's security code.")) {
                        if isSensitiveVisible {
                            Text(code)
                                .textSelection(.enabled)
                        } else {
                            Text("•••")
                        }
                    }
                }
            }
        }
    }

    /// The identity details of the item.
    @ViewBuilder
    private var identityDetails: some View {
        if let identity = item.identity {
            Section(String(localized: "Identity", comment: "Header for the identity section of a vault item.")) {
                ForEach(identityDisplayFields(identity), id: \.label) { field in
                    if field.sensitive, !isSensitiveVisible {
                        LabeledContent(field.label) {
                            Text("••••••••")
                        }
                    } else {
                        CopyableField(label: field.label, value: field.value)
                    }
                }
            }
        }
    }

    /// A row displaying a login URI with a link and copy button.
    ///
    /// - Parameter uri: The URI to display.
    private func uriField(_ uri: String) -> some View {
        LabeledContent {
            HStack {
                if let url = URL(string: uri) {
                    Link(uri, destination: url)
                        .lineLimit(1)
                } else {
                    Text(uri)
                        .textSelection(.enabled)
                        .lineLimit(1)
                }
                Button {
                    NSPasteboard.general.copyText(uri)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.borderless)
                .help(Text(String(localized: "Copy", comment: "Button to copy a field's value.")))
            }
        } label: {
            Text(String(localized: "URI", comment: "Label for a login's URI."))
        }
    }

    /// A row displaying the strength of a password.
    ///
    /// - Parameter strength: The strength to display.
    private func passwordStrengthRow(_ strength: PasswordStrength) -> some View {
        LabeledContent {
            HStack(spacing: 4) {
                Image(systemName: strength.systemImage)
                    .foregroundStyle(strength.color)
                Text(strength.localizedTitle)
                    .foregroundStyle(strength.color)
            }
        } label: {
            Text(String(localized: "Strength", comment: "Label for a password's strength."))
        }
    }

    /// The non-empty display fields of an identity.
    private func identityDisplayFields(_ identity: IdentityDetails) -> [(label: String, value: String, sensitive: Bool)] {
        var fields: [(String, String, Bool)] = []
        func add(_ label: String, _ value: String?, sensitive: Bool = false) {
            if let value, !value.isEmpty {
                fields.append((label, value, sensitive))
            }
        }
        add(String(localized: "Title", comment: "Label for an identity's title."), identity.title)
        add(String(localized: "First Name", comment: "Label for an identity's first name."), identity.firstName)
        add(String(localized: "Middle Name", comment: "Label for an identity's middle name."), identity.middleName)
        add(String(localized: "Last Name", comment: "Label for an identity's last name."), identity.lastName)
        add(String(localized: "Company", comment: "Label for an identity's company."), identity.company)
        add(String(localized: "Email", comment: "Label for an identity's email."), identity.email)
        add(String(localized: "Phone", comment: "Label for an identity's phone number."), identity.phone)
        add(String(localized: "Address", comment: "Label for an identity's address."), identity.address1)
        add(String(localized: "City", comment: "Label for an identity's city."), identity.city)
        add(String(localized: "State", comment: "Label for an identity's state."), identity.state)
        add(String(localized: "Postal Code", comment: "Label for an identity's postal code."), identity.postalCode)
        add(String(localized: "Country", comment: "Label for an identity's country."), identity.country)
        add(String(localized: "Social Security Number", comment: "Label for an identity's social security number."), identity.ssn, sensitive: true)
        add(String(localized: "Username", comment: "Label for an identity's username."), identity.username)
        add(String(localized: "Passport Number", comment: "Label for an identity's passport number."), identity.passportNumber, sensitive: true)
        add(String(localized: "License Number", comment: "Label for an identity's license number."), identity.licenseNumber, sensitive: true)
        return fields
    }
}
