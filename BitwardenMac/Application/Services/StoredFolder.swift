import Foundation

/// A snapshot of an SDK-encrypted folder. The name is ciphertext produced by the Bitwarden SDK;
/// nothing in this struct is encrypted or decrypted by the app itself.
struct StoredFolder: Codable, Equatable {
    /// The identifier of the folder.
    var id: String?

    /// The encrypted folder name.
    var name: String?

    /// The date the folder was last revised.
    var revisionDate: Date
}
