import Foundation
import Networking

// MARK: - SyncRequest

/// A request to get the user's vault data.
struct SyncRequest: Request {
    // MARK: Types

    typealias Response = SyncResponseModel

    // MARK: Properties

    /// The HTTP method for this request.
    let method = HTTPMethod.get

    /// The URL path for this request.
    let path = "/sync"
}

// MARK: - SyncResponseModel

/// API response model for the GET /sync request.
struct SyncResponseModel: JSONResponse, Equatable {
    // MARK: Static Properties

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The user's list of ciphers.
    let ciphers: [CipherDetailsResponseModel]

    /// The user's list of folders.
    let folders: [FolderResponseModel]

    /// The user's profile.
    let profile: ProfileResponseModel?
}

// MARK: - ProfileResponseModel

/// API response model for the user's profile. Field names and optionality mirror the iOS app's
/// `ProfileResponseModel`: the identifier is `id`, and the server may omit the email and security
/// stamp.
struct ProfileResponseModel: Codable, Equatable {
    // MARK: Properties

    /// The user's email address.
    let email: String?

    /// Whether the user has a premium subscription.
    let premium: Bool

    /// The user's security stamp.
    let securityStamp: String?

    /// The identifier for the user.
    let id: String
}

// MARK: - FolderResponseModel

/// API response model for a user's folder.
struct FolderResponseModel: JSONResponse, Equatable {
    // MARK: Static Properties

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The identifier for the folder.
    let id: String

    /// The folder's encrypted name.
    let name: String

    /// The date the folder was last updated.
    let revisionDate: Date
}

// MARK: - CipherDetailsResponseModel

/// API response model for a user's cipher.
struct CipherDetailsResponseModel: Codable, Equatable {
    // MARK: Properties

    /// The card data if the cipher is a card.
    let card: CipherCardModel?

    /// The identifiers for collections which contain this cipher.
    let collectionIds: [String]?

    /// The date the cipher was created.
    let creationDate: Date

    /// The date the cipher was deleted.
    let deletedDate: Date?

    /// Whether the cipher can be edited.
    let edit: Bool

    /// Whether the cipher is a favorite.
    let favorite: Bool

    /// The cipher's list of user-defined fields.
    let fields: [CipherFieldModel]?

    /// The folder identifier.
    let folderId: String?

    /// A identifier for the cipher.
    let id: String

    /// The identity data if the cipher is an identity.
    let identity: CipherIdentityModel?

    /// A key used to decrypt the cipher.
    let key: String?

    /// The login data if the cipher is a login.
    let login: CipherLoginModel?

    /// The name of the cipher.
    let name: String?

    /// The notes of the cipher.
    let notes: String?

    /// The organization identifier for the cipher.
    let organizationId: String?

    /// Whether the organization for the cipher supports TOTP.
    let organizationUseTotp: Bool

    /// The password history for this cipher.
    let passwordHistory: [CipherPasswordHistoryModel]?

    /// Whether the user needs to be re-prompted for their master password.
    let reprompt: UInt8?

    /// The date the cipher was last updated.
    let revisionDate: Date

    /// The secure note data if the cipher is a secure note.
    let secureNote: CipherSecureNoteModel?

    /// The type of the cipher.
    let type: UInt8

    /// Whether the password can be viewed.
    let viewPassword: Bool
}

// MARK: - CipherLoginModel

/// API response model for the login details of a cipher.
struct CipherLoginModel: Codable, Equatable {
    // MARK: Properties

    /// Whether the login should autofill on page load.
    let autofillOnPageLoad: Bool?

    /// The encrypted password of the login.
    let password: String?

    /// The date the password was last changed.
    let passwordRevisionDate: Date?

    /// The encrypted TOTP setup code of the login.
    let totp: String?

    /// The encrypted URIs associated with the login.
    let uris: [LoginURIModel]?

    /// The encrypted username of the login.
    let username: String?
}

// MARK: - LoginURIModel

/// API response model for a URI associated with a login.
struct LoginURIModel: Codable, Equatable {
    // MARK: Properties

    /// The URI match type.
    let match: UInt8?

    /// The encrypted URI.
    let uri: String?

    /// The encrypted checksum of the URI.
    let uriChecksum: String?
}

// MARK: - CipherCardModel

/// API response model for the card details of a cipher.
struct CipherCardModel: Codable, Equatable {
    // MARK: Properties

    /// The brand of the card.
    let brand: String?

    /// The cardholder name of the card.
    let cardholderName: String?

    /// The security code of the card.
    let code: String?

    /// The expiration month of the card.
    let expMonth: String?

    /// The expiration year of the card.
    let expYear: String?

    /// The number of the card.
    let number: String?
}

// MARK: - CipherIdentityModel

/// API response model for the identity details of a cipher.
struct CipherIdentityModel: Codable, Equatable {
    // MARK: Properties

    /// The first line of the address.
    let address1: String?

    /// The city of the address.
    let city: String?

    /// The company of the identity.
    let company: String?

    /// The country of the address.
    let country: String?

    /// The email of the identity.
    let email: String?

    /// The expiration date of the passport or license.
    let expirationDate: String?

    /// The first name of the identity.
    let firstName: String?

    /// The issue date of the passport or license.
    let issueDate: String?

    /// The issuing authority of the passport.
    let issuingAuthority: String?

    /// The last name of the identity.
    let lastName: String?

    /// The license number of the identity.
    let licenseNumber: String?

    /// The middle name of the identity.
    let middleName: String?

    /// The passport number of the identity.
    let passportNumber: String?

    /// The phone number of the identity.
    let phone: String?

    /// The postal code of the address.
    let postalCode: String?

    /// The social security number of the identity.
    let ssn: String?

    /// The state of the address.
    let state: String?

    /// The title of the identity.
    let title: String?

    /// The username of the identity.
    let username: String?
}

// MARK: - CipherSecureNoteModel

/// API response model for the secure note details of a cipher. The type is optional, mirroring
/// the iOS app's default-value handling, because some servers omit it.
struct CipherSecureNoteModel: Codable, Equatable {
    // MARK: Properties

    /// The type of the secure note.
    let type: UInt8?
}

// MARK: - CipherFieldModel

/// API response model for a user-defined field of a cipher.
struct CipherFieldModel: Codable, Equatable {
    // MARK: Properties

    /// The encrypted name of the field.
    let name: String?

    /// The type of the field.
    let type: UInt8

    /// The encrypted value of the field.
    let value: String?
}

// MARK: - CipherPasswordHistoryModel

/// API response model for the password history of a cipher.
struct CipherPasswordHistoryModel: Codable, Equatable {
    // MARK: Properties

    /// The date the password was last used.
    let lastUsedDate: Date

    /// The encrypted password.
    let password: String
}
