import Foundation

/// The card details of a vault item.
struct CardDetails: Codable, Equatable {
    /// The name of the cardholder.
    var cardholderName: String?

    /// The brand of the card.
    var brand: String?

    /// The card number.
    var number: String?

    /// The expiration month of the card.
    var expMonth: String?

    /// The expiration year of the card.
    var expYear: String?

    /// The security code of the card.
    var code: String?
}
