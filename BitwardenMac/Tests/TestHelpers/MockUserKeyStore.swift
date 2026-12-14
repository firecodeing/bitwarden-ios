import Foundation

@testable import BitwardenMac

/// A mock `UserKeyStore` which keeps the vault's secrets in memory.
final class MockUserKeyStore: UserKeyStore {
    /// Whether the vault has been created.
    var hasMasterPassword = false

    /// The email address associated with the local vault.
    var email: String?

    /// The result returned by `createVault(email:password:)`.
    var createVaultResult: Result<Void, Error> = .success(())

    /// The result returned by `userKey(password:)`.
    var userKeyResult: Result<String, Error> = .success(MockUserKeyStore.exampleUserKey)

    /// The email and password passed to `createVault(email:password:)`.
    private(set) var createVaultCalls: [(email: String, password: String)] = []

    /// The passwords passed to `userKey(password:)`.
    private(set) var userKeyPasswords: [String] = []

    /// The number of times `removeAll()` was called.
    private(set) var removeAllCallCount = 0

    /// The master password stored by `createVault(email:password:)`, used to validate unlock
    /// attempts.
    var masterPassword: String?

    /// Whether biometric unlock is available on this device.
    var isBiometricUnlockAvailable = false

    /// The result returned by `enableBiometricUnlock(password:)`.
    var enableBiometricUnlockResult: Result<Void, Error> = .success(())

    /// The result returned by `biometricUserKey()`.
    var biometricUserKeyResult: Result<String, Error> = .success(MockUserKeyStore.exampleUserKey)

    /// Whether a biometric-protected copy of the user key has been stored.
    private(set) var isBiometricUnlockEnabledState = false

    /// The passwords passed to `enableBiometricUnlock(password:)`.
    private(set) var enableBiometricUnlockPasswords: [String] = []

    /// The number of times `biometricUserKey()` was called.
    private(set) var biometricUserKeyCallCount = 0

    /// A syntactically valid example user key: 64 bytes, base64-encoded.
    static let exampleUserKey = String(repeating: "A", count: 86) + "=="

    func createVault(email: String, password: String) throws {
        createVaultCalls.append((email, password))
        if case let .failure(error) = createVaultResult { throw error }
        hasMasterPassword = true
        self.email = email
        masterPassword = password
    }

    func userKey(password: String) throws -> String {
        userKeyPasswords.append(password)
        guard password == masterPassword else {
            throw VaultServiceError.incorrectPassword
        }
        return try userKeyResult.get()
    }

    func removeAll() throws {
        removeAllCallCount += 1
        hasMasterPassword = false
        email = nil
        masterPassword = nil
        isBiometricUnlockEnabledState = false
    }

    var isBiometricUnlockEnabled: Bool {
        isBiometricUnlockEnabledState
    }

    func enableBiometricUnlock(password: String) async throws {
        enableBiometricUnlockPasswords.append(password)
        guard password == masterPassword else {
            throw VaultServiceError.incorrectPassword
        }
        if case let .failure(error) = enableBiometricUnlockResult { throw error }
        isBiometricUnlockEnabledState = true
    }

    func disableBiometricUnlock() throws {
        isBiometricUnlockEnabledState = false
    }

    func biometricUserKey() async throws -> String {
        biometricUserKeyCallCount += 1
        return try biometricUserKeyResult.get()
    }
}
