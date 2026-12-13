import Foundation

/// The login details of a vault item.
struct LoginDetails: Codable, Equatable {
    /// The username of the login.
    var username: String? = nil

    /// The password of the login.
    var password: String? = nil

    /// The TOTP setup code of the login.
    var totp: String? = nil

    /// The URIs associated with the login.
    var uris: [String]
}
