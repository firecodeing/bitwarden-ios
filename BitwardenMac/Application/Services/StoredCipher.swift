import Foundation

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
