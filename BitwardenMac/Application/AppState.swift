import Foundation

/// The lock state of the vault.
enum VaultState: Equatable {
    /// The vault is locked and its contents are unavailable.
    case locked

    /// The vault is unlocked and its contents are available.
    case unlocked
}

/// An object that manages the app-level state of the macOS app.
@MainActor
final class AppState: ObservableObject {
    /// The current lock state of the vault.
    @Published var vaultState: VaultState = .locked

    /// Locks the vault.
    func lock() {
        vaultState = .locked
    }

    /// Unlocks the vault.
    func unlock() {
        vaultState = .unlocked
    }
}
