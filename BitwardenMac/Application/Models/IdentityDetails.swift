import Foundation

/// The identity details of a vault item.
struct IdentityDetails: Codable, Equatable {
    /// The title of the identity, e.g. Mr, Ms, Dr.
    var title: String? = nil

    /// The first name of the identity.
    var firstName: String? = nil

    /// The middle name of the identity.
    var middleName: String? = nil

    /// The last name of the identity.
    var lastName: String? = nil

    /// The company of the identity.
    var company: String? = nil

    /// The email of the identity.
    var email: String? = nil

    /// The phone number of the identity.
    var phone: String? = nil

    /// The street address of the identity.
    var address1: String? = nil

    /// The city of the identity.
    var city: String? = nil

    /// The state of the identity.
    var state: String? = nil

    /// The postal code of the identity.
    var postalCode: String? = nil

    /// The country of the identity.
    var country: String? = nil

    /// The social security number of the identity.
    var ssn: String? = nil

    /// The username of the identity.
    var username: String? = nil

    /// The passport number of the identity.
    var passportNumber: String? = nil

    /// The license number of the identity.
    var licenseNumber: String? = nil
}
