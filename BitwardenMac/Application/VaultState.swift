import Foundation

/// The state of the vault.
enum VaultState: Equatable {
    /// The vault is locked and its contents are unavailable.
    case locked

    /// The vault is unlocked and its contents are available.
    case unlocked
}
