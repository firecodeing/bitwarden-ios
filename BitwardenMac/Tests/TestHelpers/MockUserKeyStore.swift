import Foundation

@testable import BitwardenMac

/// A mock `UserKeyStore` which keeps the biometric-protected user key in memory.
final class MockUserKeyStore: UserKeyStore {
    /// The result returned by `storeBiometricKey(_:)`.
    var storeBiometricKeyResult: Result<Void, Error> = .success(())

    /// The user keys passed to `storeBiometricKey(_:)`.
    private(set) var storedBiometricKeys: [String] = []

    /// The number of times `removeAll()` was called.
    private(set) var removeAllCallCount = 0

    /// Whether biometric unlock is available on this device.
    var isBiometricUnlockAvailable = false

    /// The result returned by `biometricUserKey()`.
    var biometricUserKeyResult: Result<String, Error> = .success(MockUserKeyStore.exampleUserKey)

    /// Whether a biometric-protected copy of the user key has been stored.
    private(set) var isBiometricUnlockEnabledState = false

    /// The number of times `biometricUserKey()` was called.
    private(set) var biometricUserKeyCallCount = 0

    /// A syntactically valid example user key: 64 bytes, base64-encoded.
    static let exampleUserKey = String(repeating: "A", count: 86) + "=="

    func removeAll() throws {
        removeAllCallCount += 1
        isBiometricUnlockEnabledState = false
    }

    var isBiometricUnlockEnabled: Bool {
        isBiometricUnlockEnabledState
    }

    func storeBiometricKey(_ userKey: String) async throws {
        if case let .failure(error) = storeBiometricKeyResult { throw error }
        storedBiometricKeys.append(userKey)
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
