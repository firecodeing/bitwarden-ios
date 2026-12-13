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
