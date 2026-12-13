import Foundation

/// The login details of an encrypted cipher, as returned by the SDK.
struct StoredLogin: Codable, Equatable {
    /// The encrypted username.
    var username: String?

    /// The encrypted password.
    var password: String?

    /// The encrypted TOTP setup code.
    var totp: String?

    /// The encrypted URIs.
    var uris: [String]
}

/// The card details of an encrypted cipher, as returned by the SDK.
struct StoredCard: Codable, Equatable {
    /// The encrypted name of the cardholder.
    var cardholderName: String?

    /// The encrypted brand of the card.
    var brand: String?

    /// The encrypted card number.
    var number: String?

    /// The encrypted expiration month of the card.
    var expMonth: String?

    /// The encrypted expiration year of the card.
    var expYear: String?

    /// The encrypted security code of the card.
    var code: String?
}

/// The identity details of an encrypted cipher, as returned by the SDK.
struct StoredIdentity: Codable, Equatable {
    /// The encrypted title of the identity.
    var title: String?

    /// The encrypted first name of the identity.
    var firstName: String?

    /// The encrypted middle name of the identity.
    var middleName: String?

    /// The encrypted last name of the identity.
    var lastName: String?

    /// The encrypted company of the identity.
    var company: String?

    /// The encrypted email of the identity.
    var email: String?

    /// The encrypted phone number of the identity.
    var phone: String?

    /// The encrypted street address of the identity.
    var address1: String?

    /// The encrypted city of the identity.
    var city: String?

    /// The encrypted state of the identity.
    var state: String?

    /// The encrypted postal code of the identity.
    var postalCode: String?

    /// The encrypted country of the identity.
    var country: String?

    /// The encrypted social security number of the identity.
    var ssn: String?

    /// The encrypted username of the identity.
    var username: String?

    /// The encrypted passport number of the identity.
    var passportNumber: String?

    /// The encrypted license number of the identity.
    var licenseNumber: String?
}

/// A snapshot of an SDK-encrypted cipher. All sensitive values are ciphertext produced by the
/// Bitwarden SDK; nothing in this struct is encrypted or decrypted by the app itself.
struct StoredCipher: Codable, Equatable {
    /// The identifier of the cipher.
    var id: String?

    /// The identifier of the folder containing the cipher.
    var folderId: String?

    /// The per-cipher key, wrapped by the SDK.
    var key: String?

    /// The encrypted item name.
    var name: String?

    /// The encrypted notes.
    var notes: String?

    /// The `CipherType` raw value of the cipher.
    var type: UInt8

    /// The encrypted login details, present for logins.
    var login: StoredLogin?

    /// The encrypted card details, present for cards.
    var card: StoredCard?

    /// The encrypted identity details, present for identities.
    var identity: StoredIdentity?

    /// The `SecureNoteType` raw value, present for secure notes.
    var secureNoteType: UInt8?

    /// Whether the cipher is a favorite.
    var favorite: Bool

    /// The `CipherRepromptType` raw value of the cipher.
    var reprompt: UInt8

    /// The date the cipher was created.
    var creationDate: Date

    /// The date the cipher was deleted, if it is in the trash.
    var deletedDate: Date?

    /// The date the cipher was last revised.
    var revisionDate: Date
}

/// A store which persists SDK-encrypted ciphers as JSON on disk.
protocol CipherStore: AnyObject {
    /// Returns all stored ciphers.
    func read() throws -> [StoredCipher]

    /// Replaces the stored ciphers with the provided list.
    func write(_ ciphers: [StoredCipher]) throws
}

/// The default `CipherStore` implementation backed by a JSON file in Application Support.
final class DefaultCipherStore: CipherStore {
    /// The URL of the JSON file backing the store.
    private let fileURL: URL

    /// An optional URL overriding the default storage location, for testing.
    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("BitwardenMac", isDirectory: true)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            self.fileURL = directory.appendingPathComponent("ciphers.json")
        }
    }

    func read() throws -> [StoredCipher] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder.iso8601.decode([StoredCipher].self, from: data)
    }

    func write(_ ciphers: [StoredCipher]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        let data = try encoder.encode(ciphers)
        try data.write(to: fileURL, options: .atomic)
    }
}

extension JSONDecoder {
    /// A shared decoder which uses ISO-8601 date encoding to match `DateTime` in the SDK.
    static let iso8601: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
