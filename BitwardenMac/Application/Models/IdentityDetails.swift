import Foundation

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
