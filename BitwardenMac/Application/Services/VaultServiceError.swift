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

    /// The keychain could not be read or written.
    case keychainUnavailable
}

extension VaultServiceError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .vaultLocked:
            String(localized: "The vault is locked.", comment: "Message for the vault locked error.")
        case .incorrectPassword:
            String(localized: "The master password is incorrect.", comment: "Message for the incorrect password error.")
        case .emptyPassword:
            String(localized: "A master password is required.", comment: "Message for the empty password error.")
        case .passwordMismatch:
            String(localized: "The passwords do not match.", comment: "Message for the password mismatch error.")
        case .keychainUnavailable:
            String(localized: "The keychain is unavailable.", comment: "Message for the keychain unavailable error.")
        }
    }
}
