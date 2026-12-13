import Foundation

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
