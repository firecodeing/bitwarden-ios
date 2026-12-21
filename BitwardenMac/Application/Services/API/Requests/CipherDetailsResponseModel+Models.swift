import Foundation
import Networking

// MARK: - CipherDetailsResponseModel

/// API response model for a user's cipher. Field names mirror the iOS app's
/// `CipherDetailsResponseModel` so the same server responses decode identically. Properties are
/// `var` to support local cipher creation and trash operations.
struct CipherDetailsResponseModel: JSONResponse, Equatable {
    // MARK: Static Properties

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The date the cipher was archived.
    var archivedDate: Date?

    /// The cipher's list of attachments.
    var attachments: [AttachmentResponseModel]?

    /// Bank account data if the cipher is a bank account.
    var bankAccount: CipherBankAccountModel?

    /// Card data if the cipher is a card.
    var card: CipherCardModel?

    /// The identifiers for collections which contain this cipher.
    var collectionIds: [String]?

    /// The date the cipher was created.
    var creationDate: Date

    /// The cipher's encrypted data blob.
    var data: String?

    /// The date the cipher was deleted.
    var deletedDate: Date?

    /// Driver's license data if the cipher is a driver's license.
    var driversLicense: CipherDriversLicenseModel?

    /// Whether the cipher can be edited.
    var edit: Bool

    /// Whether the cipher is a favorite.
    var favorite: Bool

    /// The cipher's list of user-defined fields.
    var fields: [CipherFieldModel]?

    /// The folder identifier.
    var folderId: String?

    /// A identifier for the cipher.
    var id: String?

    /// The identity data if the cipher is an identity.
    var identity: CipherIdentityModel?

    /// A key used to decrypt the cipher.
    var key: String?

    /// The login data if the cipher is a login.
    var login: CipherLoginModel?

    /// The name of the cipher.
    var name: String?

    /// The notes of the cipher.
    var notes: String?

    /// The organization identifier for the cipher.
    var organizationId: String?

    /// Whether the organization for the cipher supports TOTP.
    var organizationUseTotp: Bool

    /// Passport data if the cipher is a passport.
    var passport: CipherPassportModel?

    /// The password history for this cipher.
    var passwordHistory: [CipherPasswordHistoryModel]?

    /// The permissions of the cipher.
    var permissions: CipherPermissionsModel?

    /// Whether the user needs to be re-prompted for their master password.
    var reprompt: UInt8?

    /// The date the cipher was last updated.
    var revisionDate: Date

    /// Secure note data if the cipher is a secure note.
    var secureNote: CipherSecureNoteModel?

    /// SSH key if the `type` is `.sshKey`.
    var sshKey: CipherSSHKeyModel?

    /// The type of the cipher.
    var type: UInt8

    /// Whether the password can be viewed.
    var viewPassword: Bool
}

// MARK: - AttachmentResponseModel

/// API response model for a cipher attachment.
struct AttachmentResponseModel: Codable, Equatable {
    /// The attachment identifier.
    let id: String

    /// The encrypted file name.
    let fileName: String?

    /// The encrypted file size.
    let size: String?

    /// The encrypted key used to decrypt the attachment.
    let key: String?
}

// MARK: - CipherBankAccountModel

/// API response model for the bank account details of a cipher.
struct CipherBankAccountModel: Codable, Equatable {
    /// The encrypted account holder name.
    let holder: String?

    /// The encrypted routing number.
    let routingNumber: String?

    /// The encrypted account number.
    let accountNumber: String?

    /// The encrypted IBAN.
    let iban: String?

    /// The encrypted SWIFT/BIC code.
    let swiftBic: String?
}

// MARK: - CipherDriversLicenseModel

/// API response model for the driver's license details of a cipher.
struct CipherDriversLicenseModel: Codable, Equatable {
    /// The encrypted license number.
    let number: String?

    /// The encrypted issue date.
    let issueDate: String?

    /// The encrypted expiration date.
    let expirationDate: String?
}

// MARK: - CipherPassportModel

/// API response model for the passport details of a cipher.
struct CipherPassportModel: Codable, Equatable {
    /// The encrypted passport number.
    let number: String?

    /// The encrypted issue date.
    let issueDate: String?

    /// The encrypted expiration date.
    let expirationDate: String?

    /// The encrypted issuing country.
    let issuingCountry: String?
}

// MARK: - CipherPermissionsModel

/// API response model for the permissions of a cipher.
struct CipherPermissionsModel: Codable, Equatable {
    /// Whether the cipher can be edited.
    let canEdit: Bool?

    /// Whether the password can be viewed.
    let canViewPassword: Bool?
}

// MARK: - CipherSSHKeyModel

/// API response model for the SSH key details of a cipher.
struct CipherSSHKeyModel: Codable, Equatable {
    /// The encrypted private key.
    let privateKey: String?

    /// The encrypted public key.
    let publicKey: String?

    /// The encrypted key fingerprint.
    let fingerprint: String?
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
