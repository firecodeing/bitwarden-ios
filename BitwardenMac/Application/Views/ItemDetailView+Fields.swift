import SwiftUI

extension ItemDetailView {
    // MARK: Instance Properties

    /// The name, favorite, and category-specific fields of the item.
    @ViewBuilder var itemFields: some View {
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
    var hasSensitiveFields: Bool {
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
    @ViewBuilder var itemDetailsSection: some View {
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
    @ViewBuilder var loginDetails: some View {
        if let login = item.login {
            Section(String(localized: "Login", comment: "Header for the login section of a vault item.")) {
                if let username = login.username, !username.isEmpty {
                    CopyableField(
                        label: String(
                            localized: "Username",
                            comment: "Label for a login's username.",
                        ),
                        value: username,
                    )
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
    @ViewBuilder var cardDetails: some View {
        if let card = item.card {
            Section(String(localized: "Card", comment: "Header for the card section of a vault item.")) {
                if let cardholderName = card.cardholderName, !cardholderName.isEmpty {
                    CopyableField(
                        label: String(
                            localized: "Cardholder Name",
                            comment: "Label for a card's cardholder name.",
                        ),
                        value: cardholderName,
                    )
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
    @ViewBuilder var identityDetails: some View {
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

    // MARK: Methods

    /// A row displaying a login URI with a link and copy button.
    ///
    /// - Parameter uri: The URI to display.
    func uriField(_ uri: String) -> some View {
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
    func passwordStrengthRow(_ strength: PasswordStrength) -> some View {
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
    func identityDisplayFields(_ identity: IdentityDetails) -> [IdentityDisplayField] {
        var fields: [IdentityDisplayField] = []
        func add(_ label: String, _ value: String?, sensitive: Bool = false) {
            if let value, !value.isEmpty {
                fields.append(IdentityDisplayField(label: label, value: value, sensitive: sensitive))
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
        add(
            String(
                localized: "Social Security Number",
                comment: "Label for an identity's social security number.",
            ),
            identity.ssn,
            sensitive: true,
        )
        add(String(localized: "Username", comment: "Label for an identity's username."), identity.username)
        add(
            String(
                localized: "Passport Number",
                comment: "Label for an identity's passport number.",
            ),
            identity.passportNumber,
            sensitive: true,
        )
        add(
            String(
                localized: "License Number",
                comment: "Label for an identity's license number.",
            ),
            identity.licenseNumber,
            sensitive: true,
        )
        return fields
    }
}
