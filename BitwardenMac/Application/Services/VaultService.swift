import Foundation

/// An error thrown by the vault service.
enum VaultServiceError: Error, Equatable {
    /// The vault is locked and the operation cannot be performed.
    case vaultLocked

    /// The provided password is incorrect.
    case incorrectPassword

    /// The master password was not provided.
    case emptyPassword

    /// The passwords entered do not match.
    case passwordMismatch
}

/// A service which manages the vault, using the Bitwarden SDK for all cryptographic operations.
protocol VaultService: AnyObject {
    /// Whether the vault has been set up with a master password.
    var isVaultCreated: Bool { get }

    /// The email address associated with the local vault.
    var email: String { get }

    /// Creates the local vault with the provided email and master password.
    func createVault(email: String, password: String) async throws

    /// Unlocks the vault with the provided master password.
    func unlock(password: String) async throws

    /// Locks the vault, discarding the in-memory cryptography keys.
    func lock() async

    /// Returns all vault items, decrypted.
    func items() async throws -> [VaultItem]

    /// Encrypts and saves the provided vault item.
    func save(_ item: VaultItem) async throws

    /// Moves the item with the provided identifier to the trash.
    func delete(id: String) async throws

    /// Restores the item with the provided identifier from the trash.
    func restore(id: String) async throws

    /// Permanently removes the item with the provided identifier.
    func deletePermanently(id: String) async throws

    /// Empties the trash, permanently removing all deleted items.
    func emptyTrash() async throws
}
