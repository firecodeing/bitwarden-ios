import XCTest

@testable import BitwardenMac

// MARK: - DefaultVaultServiceBiometricTests

class DefaultVaultServiceBiometricTests: BitwardenMacTestCase {
    // MARK: Properties

    var apiClient: MockAPIClient!
    var cipherStore: MockCipherStore!
    var folderStore: MockFolderStore!
    var sessionStore: MockSessionStore!
    var subject: DefaultVaultService!
    var userKeyStore: MockUserKeyStore!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        apiClient = MockAPIClient()
        cipherStore = MockCipherStore()
        folderStore = MockFolderStore()
        sessionStore = MockSessionStore()
        userKeyStore = MockUserKeyStore()
        subject = DefaultVaultService(
            userKeyStore: userKeyStore,
            cipherStore: cipherStore,
            folderStore: folderStore,
            apiClient: apiClient,
            sessionStore: sessionStore,
        )
    }

    override func tearDown() {
        apiClient = nil
        cipherStore = nil
        folderStore = nil
        sessionStore = nil
        subject = nil
        userKeyStore = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `isBiometricUnlockAvailable` requires the user to be signed in and biometrics to be
    /// available on the device.
    func test_isBiometricUnlockAvailable() async {
        XCTAssertFalse(subject.isBiometricUnlockAvailable)

        userKeyStore.isBiometricUnlockAvailable = true
        XCTAssertFalse(subject.isBiometricUnlockAvailable)

        try? await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        XCTAssertTrue(subject.isBiometricUnlockAvailable)
    }

    /// `enableBiometricUnlock(password:)` throws `vaultLocked` when the user isn't signed in.
    func test_enableBiometricUnlock_notSignedIn() async {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.enableBiometricUnlock(password: "password123")
        }
    }

    /// `enableBiometricUnlock(password:)` throws when the password doesn't match and reports the
    /// store as unchanged.
    func test_enableBiometricUnlock_incorrectPassword() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        await subject.lock()

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await self.subject.enableBiometricUnlock(password: "wrong-password")
        }
        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `enableBiometricUnlock(password:)` stores the account's decrypted user key in the
    /// biometric-protected store.
    func test_enableBiometricUnlock_success() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)

        try await subject.enableBiometricUnlock(password: "password123")

        XCTAssertTrue(subject.isBiometricUnlockEnabled)
        XCTAssertEqual(userKeyStore.storedBiometricKeys.count, 1)
        XCTAssertFalse(userKeyStore.storedBiometricKeys[0].isEmpty)
    }

    /// `disableBiometricUnlock()` removes the biometric-protected user key.
    func test_disableBiometricUnlock() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        try await subject.enableBiometricUnlock(password: "password123")

        try subject.disableBiometricUnlock()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `unlockWithBiometrics()` unlocks the vault with the biometric-protected user key.
    func test_unlockWithBiometrics() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        try await subject.enableBiometricUnlock(password: "password123")
        await subject.lock()

        try await subject.unlockWithBiometrics()
        let items = try await subject.items()

        XCTAssertEqual(userKeyStore.biometricUserKeyCallCount, 1)
        XCTAssertTrue(items.isEmpty)
    }

    /// `unlockWithBiometrics()` throws `vaultLocked` when the user isn't signed in.
    func test_unlockWithBiometrics_notSignedIn() async {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.unlockWithBiometrics()
        }
    }

    /// `signOut()` removes the biometric-protected user key along with the session and cached
    /// ciphers.
    func test_signOut_clearsBiometricKey() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        try await subject.enableBiometricUnlock(password: "password123")
        XCTAssertTrue(subject.isBiometricUnlockEnabled)

        try await subject.signOut()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
        XCTAssertEqual(userKeyStore.removeAllCallCount, 1)
    }
}
