import Foundation
import Security

/// A store which manages the biometric-protected user key in the keychain.
protocol UserKeyStore: AnyObject {
    /// Removes all stored keys, including legacy items from earlier app versions.
    func removeAll() throws

    /// Whether biometric unlock is available on this device.
    var isBiometricUnlockAvailable: Bool { get }

    /// Whether a biometric-protected copy of the user key has been stored.
    var isBiometricUnlockEnabled: Bool { get }

    /// Evaluates biometric authentication and, on success, stores a biometric-protected copy of
    /// the user key.
    ///
    /// - Parameter userKey: The account's decrypted user key to protect.
    func storeBiometricKey(_ userKey: String) async throws

    /// Removes the biometric-protected copy of the user key.
    func disableBiometricUnlock() throws

    /// Returns the user key after authenticating with biometrics.
    func biometricUserKey() async throws -> String
}
