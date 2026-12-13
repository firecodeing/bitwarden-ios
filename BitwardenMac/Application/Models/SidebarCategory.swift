import SwiftUI

/// The categories displayed in the vault sidebar.
enum SidebarCategory: String, CaseIterable, Identifiable {
    /// All items in the vault, excluding the trash.
    case allItems

    /// Items marked as favorites.
    case favorites

    /// Login items.
    case logins

    /// Card items.
    case creditCards

    /// Secure note items.
    case secureNotes

    /// Identity items.
    case identities

    /// Deleted items.
    case trash

    /// The identifier of the category.
    var id: String { rawValue }

    /// The localized name of the category.
    var localizedTitle: String {
        switch self {
        case .allItems:
            String(localized: "All Items", comment: "Title for the all items category.")
        case .favorites:
            String(localized: "Favorites", comment: "Title for the favorites category.")
        case .logins:
            String(localized: "Logins", comment: "Title for the logins category.")
        case .creditCards:
            String(localized: "Credit Cards", comment: "Title for the credit cards category.")
        case .secureNotes:
            String(localized: "Secure Notes", comment: "Title for the secure notes category.")
        case .identities:
            String(localized: "Identities", comment: "Title for the identities category.")
        case .trash:
            String(localized: "Trash", comment: "Title for the trash category.")
        }
    }

    /// The icon representing the category.
    var systemImage: String {
        switch self {
        case .allItems: "square.grid.2x2"
        case .favorites: "star"
        case .logins: "key"
        case .creditCards: "creditcard"
        case .secureNotes: "note.text"
        case .identities: "person.text.rectangle"
        case .trash: "trash"
        }
    }

    /// The sidebar categories shown in the main section of the sidebar.
    static let mainCategories: [SidebarCategory] = [.allItems, .favorites, .logins, .creditCards, .secureNotes, .identities]

    /// Whether the provided vault item belongs in this category.
    func contains(_ item: VaultItem) -> Bool {
        switch self {
        case .allItems:
            item.deletedDate == nil
        case .favorites:
            item.favorite && item.deletedDate == nil
        case .logins:
            item.category == .login && item.deletedDate == nil
        case .creditCards:
            item.category == .card && item.deletedDate == nil
        case .secureNotes:
            item.category == .secureNote && item.deletedDate == nil
        case .identities:
            item.category == .identity && item.deletedDate == nil
        case .trash:
            item.deletedDate != nil
        }
    }
}
