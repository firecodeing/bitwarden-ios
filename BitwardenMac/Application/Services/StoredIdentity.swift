import Foundation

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
