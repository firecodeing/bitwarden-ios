import Foundation

/// The login details of a vault item.
struct LoginDetails: Codable, Equatable {
    /// The username of the login.
    var username: String?

    /// The password of the login.
    var password: String?

    /// The TOTP setup code of the login.
    var totp: String?

    /// The URIs associated with the login.
    var uris: [String]
}

/// The card details of a vault item.
struct CardDetails: Codable, Equatable {
    /// The name of the cardholder.
    var cardholderName: String?

    /// The brand of the card.
    var brand: String?

    /// The card number.
    var number: String?

    /// The expiration month of the card.
    var expMonth: String?

    /// The expiration year of the card.
    var expYear: String?

    /// The security code of the card.
    var code: String?
}

/// The identity details of a vault item.
struct IdentityDetails: Codable, Equatable {
    /// The title of the identity, e.g. Mr, Ms, Dr.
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
    var username: String?

    /// The passport number of the identity.
    var passportNumber: String?

    /// The license number of the identity.
    var licenseNumber: String?
}

/// A decrypted vault item.
struct VaultItem: Identifiable, Equatable {
    /// The identifier of the item.
    var id: String

    /// The name of the item.
    var name: String

    /// The category of the item.
    var category: VaultItemCategory

    /// The notes of the item.
    var notes: String?

    /// The login details of the item, present for logins.
    var login: LoginDetails?

    /// The card details of the item, present for cards.
    var card: CardDetails?

    /// The identity details of the item, present for identities.
    var identity: IdentityDetails?

    /// Whether the item is a favorite.
    var favorite: Bool

    /// The date the item was deleted, if it is in the trash.
    var deletedDate: Date?

    /// The date the item was created.
    var creationDate: Date

    /// The date the item was last revised.
    var revisionDate: Date

    /// A subtitle summarizing the item for display in lists.
    var subtitle: String? {
        switch category {
        case .login:
            login?.username
        case .card:
            card?.brand
        case .identity:
            [identity?.firstName, identity?.lastName].compactMap(\.self).joined(separator: " ")
        case .secureNote:
            notes
        }
    }

    /// Creates a new empty vault item of the provided category.
    init(category: VaultItemCategory) {
        id = UUID().uuidString
        name = ""
        self.category = category
        notes = nil
        login = category == .login ? LoginDetails(username: nil, password: nil, totp: nil, uris: []) : nil
        card = category == .card ? CardDetails(
            cardholderName: nil,
            brand: nil,
            number: nil,
            expMonth: nil,
            expYear: nil,
            code: nil,
        ) : nil
        identity = category == .identity ? IdentityDetails(
            title: nil,
            firstName: nil,
            middleName: nil,
            lastName: nil,
            company: nil,
            email: nil,
            phone: nil,
            address1: nil,
            city: nil,
            state: nil,
            postalCode: nil,
            country: nil,
            ssn: nil,
            username: nil,
            passportNumber: nil,
            licenseNumber: nil,
        ) : nil
        favorite = false
        deletedDate = nil
        creationDate = Date()
        revisionDate = Date()
    }
}
