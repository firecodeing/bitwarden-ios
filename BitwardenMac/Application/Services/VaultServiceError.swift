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

    /// Biometric unlock isn't available on this device or hasn't been set up.
    case biometryUnavailable

    /// Biometric authentication failed or was canceled by the user.
    case biometryFailed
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
        case .biometryUnavailable:
            String(localized: "Biometric unlock is not available.", comment: "Message for the biometrics unavailable error.")
        case .biometryFailed:
            String(localized: "Biometric authentication failed.", comment: "Message for the biometrics failed error.")
        }
    }
}
