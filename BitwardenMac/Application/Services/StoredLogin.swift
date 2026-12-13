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
