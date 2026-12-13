import Foundation

@testable import BitwardenMac

extension VaultItem {
    /// A fixture matching the provided category, with the provided name.
    static func fixture(
        name: String = "Example Item",
        category: VaultItemCategory = .login,
    ) -> VaultItem {
        var item = VaultItem(category: category)
        item.name = name
        item.notes = category == .secureNote ? "Example note." : nil
        item.login?.username = category == .login ? "user@example.com" : nil
        item.login?.password = category == .login ? "hunter2" : nil
        item.card?.brand = category == .card ? "Visa" : nil
        item.identity?.firstName = category == .identity ? "First" : nil
        item.identity?.lastName = category == .identity ? "Last" : nil
        return item
    }
}
