import Foundation

/// The card details of a vault item.
struct CardDetails: Codable, Equatable {
    /// The name of the cardholder.
    var cardholderName: String? = nil

    /// The brand of the card.
    var brand: String? = nil

    /// The card number.
    var number: String? = nil

    /// The expiration month of the card.
    var expMonth: String? = nil

    /// The expiration year of the card.
    var expYear: String? = nil

    /// The security code of the card.
    var code: String? = nil
}
