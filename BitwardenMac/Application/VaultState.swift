import Foundation

/// The state of the vault.
enum VaultState: Equatable {
    /// No vault has been created yet and the user is setting one up.
    case settingUp

    /// The vault is locked and its contents are unavailable.
    case locked

    /// The vault is unlocked and its contents are available.
    case unlocked
}
