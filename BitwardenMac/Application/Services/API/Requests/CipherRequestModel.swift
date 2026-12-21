import BitwardenSdk
import Foundation
import Networking

// MARK: - CipherRequestModel

/// API request model for adding or updating a cipher. Field names mirror the iOS app's
/// `CipherRequestModel` so the same requests are sent to the server.
struct CipherRequestModel: JSONRequestBody, Equatable {
    // MARK: Static Properties

    static let encoder = JSONEncoder()

    // MARK: Properties

    /// The date the cipher was archived.
    let archivedDate: Date?

    /// The cipher's encrypted data blob.
    let data: String?

    /// The hex-encoded ID of the key used to encrypt this cipher's fields.
    let encryptedByKeyId: String?

    /// The ID of the user that encrypted the cipher.
    let encryptedFor: String?

    /// Whether the cipher is a favorite.
    let favorite: Bool

    /// The cipher's list of user-defined fields.
    let fields: [CipherFieldModel]?

    /// The folder identifier.
    let folderId: String?

    /// Identity data if the cipher is an identity.
    let identity: CipherIdentityModel?

    /// The date the cipher was last updated.
    let lastKnownRevisionDate: Date

    /// Login data if the cipher is a login.
    let login: CipherLoginModel?

    /// Card data if the cipher is a card.
    let card: CipherCardModel?

    /// The cipher's key.
    let key: String?

    /// The name of the cipher.
    let name: String?

    /// Notes contained within the cipher.
    let notes: String?

    /// The organization identifier for the cipher.
    let organizationID: String?

    /// Secure note data if the cipher is a secure note.
    let secureNote: CipherSecureNoteModel?

    /// The type of the cipher.
    let type: UInt8

    /// Whether the user needs to be re-prompted for their master password.
    let reprompt: UInt8?
}

extension CipherRequestModel {
    // swiftlint:disable function_body_length
    /// Initialize a `CipherRequestModel` from an SDK `Cipher`.
    ///
    /// - Parameters:
    ///   - cipher: The SDK cipher to send to the server.
    ///   - encryptedByKeyId: The hex-encoded ID of the key used to encrypt the cipher's fields.
    ///   - encryptedFor: The ID of the user that encrypted the cipher.
    init(cipher: BitwardenSdk.Cipher, encryptedByKeyId: String? = nil, encryptedFor: String? = nil) {
        self.init(
            archivedDate: cipher.archivedDate,
            data: cipher.data,
            encryptedByKeyId: encryptedByKeyId,
            encryptedFor: encryptedFor,
            favorite: cipher.favorite,
            fields: cipher.fields?.compactMap { field in
                CipherFieldModel(name: field.name, type: field.type.rawValue, value: field.value)
            },
            folderId: cipher.folderId,
            identity: cipher.identity.map { identity in
                CipherIdentityModel(
                    address1: identity.address1,
                    city: identity.city,
                    company: identity.company,
                    country: identity.country,
                    email: identity.email,
                    expirationDate: nil,
                    firstName: identity.firstName,
                    issueDate: nil,
                    issuingAuthority: nil,
                    lastName: identity.lastName,
                    licenseNumber: identity.licenseNumber,
                    middleName: identity.middleName,
                    passportNumber: identity.passportNumber,
                    phone: identity.phone,
                    postalCode: identity.postalCode,
                    ssn: identity.ssn,
                    state: identity.state,
                    title: identity.title,
                    username: identity.username,
                )
            },
            lastKnownRevisionDate: cipher.revisionDate,
            login: cipher.login.map { login in
                CipherLoginModel(
                    autofillOnPageLoad: login.autofillOnPageLoad,
                    password: login.password,
                    passwordRevisionDate: login.passwordRevisionDate,
                    totp: login.totp,
                    uris: login.uris?.compactMap { uri in
                        LoginURIModel(
                            match: uri.match?.rawValue,
                            uri: uri.uri,
                            uriChecksum: uri.uriChecksum,
                        )
                    },
                    username: login.username,
                )
            },
            card: cipher.card.map { card in
                CipherCardModel(
                    brand: card.brand,
                    cardholderName: card.cardholderName,
                    code: card.code,
                    expMonth: card.expMonth,
                    expYear: card.expYear,
                    number: card.number,
                )
            },
            key: cipher.key,
            name: cipher.name,
            notes: cipher.notes,
            organizationID: cipher.organizationId,
            secureNote: cipher.secureNote.map { note in
                CipherSecureNoteModel(type: note.type.rawValue)
            },
            type: cipher.type.rawValue,
            reprompt: cipher.reprompt.rawValue,
        )
    }
    // swiftlint:enable function_body_length
}

// MARK: - AddCipherRequest

/// A request to add a new cipher to the user's vault.
struct AddCipherRequest: Request {
    // MARK: Types

    typealias Response = CipherDetailsResponseModel

    // MARK: Properties

    /// The body of the request.
    var body: CipherRequestModel? {
        requestModel
    }

    /// The HTTP method for this request.
    let method = HTTPMethod.post

    /// The URL path for this request.
    let path = "/ciphers"

    /// The request details to include in the body of the request.
    let requestModel: CipherRequestModel

    /// Initializes an add cipher request.
    ///
    /// - Parameters:
    ///   - cipher: The SDK cipher to add.
    ///   - encryptedByKeyId: The hex-encoded ID of the key used to encrypt the cipher's fields.
    ///   - encryptedFor: The ID of the user that encrypted the cipher.
    init(cipher: BitwardenSdk.Cipher, encryptedByKeyId: String? = nil, encryptedFor: String? = nil) {
        requestModel = CipherRequestModel(
            cipher: cipher,
            encryptedByKeyId: encryptedByKeyId,
            encryptedFor: encryptedFor,
        )
    }
}
