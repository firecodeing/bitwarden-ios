import Foundation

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
