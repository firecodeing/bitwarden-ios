import Foundation
import Security

/// A store which persists the local vault's secrets in the keychain.
protocol UserKeyStore: AnyObject {
    /// Whether the vault has been created and an encrypted user key has been stored.
    var hasMasterPassword: Bool { get }

    /// The email address associated with the local vault, if set.
    var email: String? { get }

    /// Creates the vault by storing the provided email and a random user key encrypted with a
    /// key derived from the master password. The master password itself is never stored.
    func createVault(email: String, password: String) throws

    /// Returns the decrypted user key if the provided password successfully decrypts the stored
    /// user key, otherwise throws `VaultServiceError.incorrectPassword`.
    func userKey(password: String) throws -> String

    /// Removes all vault secrets from the keychain.
    func removeAll() throws

    /// Whether biometric unlock is available on this device.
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

    /// Returns the user key after authenticating with biometrics.
    func biometricUserKey() async throws -> String
}
