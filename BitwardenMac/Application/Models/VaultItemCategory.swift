import SwiftUI

/// The type of a vault item, which determines the item's icon and the form fields it displays.
enum VaultItemCategory: String, CaseIterable, Codable {
    /// A login with a username, password, and optional TOTP code and URIs.
    case login

    /// A secure note with a body of free-form text.
    case secureNote

    /// A credit or debit card.
    case card

    /// An identity with personal information.
    case identity

    /// The `CipherType` value matching this category.
    var cipherTypeRawValue: UInt8 {
        switch self {
        case .login: 1
        case .secureNote: 2
        case .card: 3
        case .identity: 4
        }
    }

    /// The localized name of the category.
    var localizedTitle: String {
        switch self {
        case .login:
            String(localized: "Logins", comment: "Title for the logins category.")
        case .secureNote:
            String(localized: "Secure Notes", comment: "Title for the secure notes category.")
        case .card:
            String(localized: "Cards", comment: "Title for the cards category.")
        case .identity:
            String(localized: "Identities", comment: "Title for the identities category.")
        }
    }

    /// The icon representing the category.
    var systemImage: String {
        switch self {
        case .login: "key.fill"
        case .secureNote: "note.text"
        case .card: "creditcard.fill"
        case .identity: "person.text.rectangle"
        }
    }

    /// The category for the provided `CipherType` raw value, if one exists.
    init?(cipherTypeRawValue: UInt8) {
        guard let category = VaultItemCategory.allCases.first(where: { $0.cipherTypeRawValue == cipherTypeRawValue }) else {
            return nil
        }
        self = category
    }
}

extension VaultItemCategory: Identifiable {
    /// The identifier of the category.
    var id: String { rawValue }
}
