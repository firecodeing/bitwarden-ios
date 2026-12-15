import Foundation

/// The editable state of the item form, holding plain-text values before they are encrypted by
/// the vault service.
struct ItemFormState {
    /// The name of the item.
    var name = ""

    /// The identifier of the folder containing the item, if any.
    var folderId: String?

    /// The notes of the item.
    var notes = ""

    /// Whether the item is a favorite.
    var favorite = false

    /// The login details of the item.
    var login = LoginDetails(uris: [])

    /// The card details of the item.
    var card = CardDetails()

    /// The identity details of the item.
    var identity = IdentityDetails()

    /// The identifier of the item, preserved when editing an existing item.
    private var id: String?

    /// The creation date of the item, preserved when editing an existing item.
    private var creationDate = Date()

    /// The deleted date of the item, preserved when editing an existing item.
    private var deletedDate: Date?

    /// The category of the item.
    private var category = VaultItemCategory.login

    /// Initializes the form state from an existing vault item.
    ///
    /// - Parameter item: The item to edit.
    init(item: VaultItem) {
        name = item.name
        folderId = item.folderId
        notes = item.notes ?? ""
        favorite = item.favorite
        login = item.login ?? LoginDetails(uris: [])
        card = item.card ?? CardDetails()
        identity = item.identity ?? IdentityDetails()
        id = item.id
        creationDate = item.creationDate
        deletedDate = item.deletedDate
        category = item.category
    }

    /// Builds a vault item from the form state, ready to be encrypted by the vault service.
    var vaultItem: VaultItem {
        var item = VaultItem(category: category)
        if let id {
            item.id = id
        }
        item.name = name
        item.folderId = folderId
        item.notes = notes.isEmpty ? nil : notes
        item.favorite = favorite
        // login.uris = login.uris.filter { !$0.isEmpty }
        item.login = category == .login ? login : nil
        item.card = category == .card ? card : nil
        item.identity = category == .identity ? identity : nil
        item.deletedDate = deletedDate
        item.creationDate = creationDate
        item.revisionDate = Date()
        return item
    }
}
