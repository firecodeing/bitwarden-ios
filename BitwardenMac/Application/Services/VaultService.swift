import Foundation

/// A service which manages the vault, using the Bitwarden SDK for all cryptographic operations.
protocol VaultService: AnyObject {
    /// Whether the user is signed in to a Bitwarden account.
    var isSignedIn: Bool { get }

    /// The email address of the signed-in account, if any.
    var accountEmail: String? { get }

    /// The host of the server the app communicates with.
    var serverHost: String { get }

    /// Signs in to a Bitwarden account with the provided email and master password, initializes
    /// the vault's cryptography and syncs the account's vault data.
    ///
    /// - Parameters:
    ///   - email: The email address of the account.
    ///   - password: The master password of the account.
    ///   - serverURL: The base URL of a self-hosted server, or `nil` to use the previously
    ///     configured server or the default Bitwarden server.
    func signIn(email: String, password: String, serverURL: URL?) async throws

    /// Signs out of the Bitwarden account and removes the cached account data.
    func signOut() async throws

    /// Syncs the signed-in account's vault data with the server.
    func sync() async throws

    /// Returns all vault folders, decrypted.
    func folders() async throws -> [VaultFolder]

    /// Creates a new folder with the provided name, encrypting the name with the SDK and pushing
    /// the folder to the server when signed in.
    ///
    /// - Parameter name: The plaintext name of the folder.
    /// - Returns: The identifier of the created folder.
    ///
    @discardableResult
    func createFolder(named name: String) async throws -> String

    /// Renames the folder with the provided identifier, encrypting the name with the SDK and
    /// pushing the change to the server when signed in.
    ///
    /// - Parameters:
    ///   - id: The identifier of the folder to rename.
    ///   - name: The new plaintext name of the folder.
    ///
    func renameFolder(id: String, to name: String) async throws

    /// Deletes the folder with the provided identifier, both from the server when signed in and
    /// from the cached vault. Items in the folder are moved out of it.
    ///
    /// - Parameter id: The identifier of the folder to delete.
    ///
    func deleteFolder(id: String) async throws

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

    /// Whether biometric unlock is available on this device and the vault has been created.
    var isBiometricUnlockAvailable: Bool { get }

    /// Whether a biometric-protected copy of the user key has been stored.
    var isBiometricUnlockEnabled: Bool { get }

    /// Evaluates biometric authentication and, on success, stores a biometric-protected copy of
    /// the user key.
    ///
    /// - Parameter password: The master password, which is validated before biometrics are
    ///   evaluated.
    func enableBiometricUnlock(password: String) async throws

    /// Removes the biometric-protected copy of the user key.
    func disableBiometricUnlock() throws

    /// Unlocks the vault by authenticating with biometrics.
    func unlockWithBiometrics() async throws
}
