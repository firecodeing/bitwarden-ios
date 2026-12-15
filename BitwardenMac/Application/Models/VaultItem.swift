import Foundation

/// A decrypted vault item.
struct VaultItem: Identifiable, Equatable {
    /// The identifier of the item.
    var id: String

    /// The identifier of the folder containing the item, if any.
    var folderId: String?

    /// The name of the item.
    var name: String

    /// The category of the item.
    var category: VaultItemCategory

    /// The notes of the item.
    var notes: String?

    /// The login details of the item, present for logins.
    var login: LoginDetails?

    /// The card details of the item, present for cards.
    var card: CardDetails?

    /// The identity details of the item, present for identities.
    var identity: IdentityDetails?

    /// Whether the item is a favorite.
    var favorite: Bool

    /// The date the item was deleted, if it is in the trash.
    var deletedDate: Date?

    /// The date the item was created.
    var creationDate: Date

    /// The date the item was last revised.
    var revisionDate: Date

    /// A subtitle summarizing the item for display in lists.
    var subtitle: String? {
        switch category {
        case .login:
            login?.username
        case .card:
            card?.brand
        case .identity:
            [identity?.firstName, identity?.lastName].compactMap(\.self).joined(separator: " ")
        case .secureNote:
            notes
        }
    }

    /// Creates a new empty vault item of the provided category.
    ///
    /// The identifier is normalized to lowercase to match the casing the SDK uses when it
    /// round-trips UUIDs across the FFI boundary.
    init(category: VaultItemCategory) {
        id = UUID().uuidString.lowercased()
        folderId = nil
        name = ""
        self.category = category
        notes = nil
        login = category == .login ? LoginDetails(username: nil, password: nil, totp: nil, uris: []) : nil
        card = category == .card ? CardDetails(
            cardholderName: nil,
            brand: nil,
            number: nil,
            expMonth: nil,
            expYear: nil,
            code: nil,
        ) : nil
        identity = category == .identity ? IdentityDetails(
            title: nil,
            firstName: nil,
            middleName: nil,
            lastName: nil,
            company: nil,
            email: nil,
            phone: nil,
            address1: nil,
            city: nil,
            state: nil,
            postalCode: nil,
            country: nil,
            ssn: nil,
            username: nil,
            passportNumber: nil,
            licenseNumber: nil,
        ) : nil
        favorite = false
        deletedDate = nil
        creationDate = Date()
        revisionDate = Date()
    }
}
