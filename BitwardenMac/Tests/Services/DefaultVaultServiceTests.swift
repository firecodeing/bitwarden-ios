import XCTest

@testable import BitwardenMac

// MARK: - DefaultVaultServiceTests

class DefaultVaultServiceTests: BitwardenMacTestCase {
    // MARK: Properties

    var cipherStore: MockCipherStore!
    var subject: DefaultVaultService!
    var userKeyStore: MockUserKeyStore!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        cipherStore = MockCipherStore()
        userKeyStore = MockUserKeyStore()
        subject = DefaultVaultService(userKeyStore: userKeyStore, cipherStore: cipherStore)
    }

    override func tearDown() {
        cipherStore = nil
        subject = nil
        userKeyStore = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `createVault(email:password:)` throws `emptyPassword` for an empty password and doesn't
    /// touch the user key store.
    func test_createVault_emptyPassword() async {
        await assertAsyncThrows(error: VaultServiceError.emptyPassword) {
            try await self.subject.createVault(email: "user@example.com", password: "")
        }
        XCTAssertTrue(userKeyStore.createVaultCalls.isEmpty)
    }

    /// `createVault(email:password:)` stores the vault secrets and reports the vault as created.
    func test_createVault_success() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")

        XCTAssertEqual(userKeyStore.createVaultCalls.count, 1)
        XCTAssertEqual(userKeyStore.createVaultCalls[0].email, "user@example.com")
        XCTAssertTrue(subject.isVaultCreated)
        XCTAssertEqual(subject.email, "user@example.com")
    }

    /// `unlock(password:)` throws `emptyPassword` for an empty password.
    func test_unlock_emptyPassword() async {
        await assertAsyncThrows(error: VaultServiceError.emptyPassword) {
            try await subject.unlock(password: "")
        }
    }

    /// `unlock(password:)` throws when the provided password doesn't match the stored master
    /// password.
    func test_unlock_incorrectPassword() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await subject.unlock(password: "wrong-password")
        }
    }

    /// Vault operations throw `vaultLocked` before the vault has been unlocked and don't read
    /// from the cipher store.
    func test_operations_throwWhenLocked() async {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.items() }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.save(.fixture()) }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.delete(id: "1") }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.restore(id: "1") }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.emptyTrash() }
        XCTAssertEqual(cipherStore.readCallCount, 0)
    }

    /// `lock()` discards the in-memory crypto keys, requiring the vault to be unlocked again.
    func test_lock() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")

        await subject.lock()

        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.items() }
    }

    /// A saved item can be read back, decrypted by the SDK.
    func test_save_roundTrip() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        var item = VaultItem.fixture(name: "My Item", category: .login)
        item.login?.username = "user@example.com"
        item.login?.password = "hunter2"

        try await subject.save(item)
        let items = try await subject.items()

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].name, "My Item")
        XCTAssertEqual(items[0].login?.username, "user@example.com")
        XCTAssertEqual(items[0].login?.password, "hunter2")
    }

    /// `delete(id:)` marks the item as deleted without removing it from the store.
    func test_delete_movesToTrash() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        let item = VaultItem.fixture()
        try await subject.save(item)

        try await subject.delete(id: item.id)
        let items = try await subject.items()

        XCTAssertNotNil(items.first?.deletedDate)
    }

    /// `restore(id:)` removes the deleted date from a trashed item.
    func test_restore() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        let item = VaultItem.fixture()
        try await subject.save(item)
        try await subject.delete(id: item.id)

        try await subject.restore(id: item.id)
        let items = try await subject.items()

        XCTAssertNil(items.first?.deletedDate)
    }

    /// `deletePermanently(id:)` removes the item from the store entirely.
    func test_deletePermanently() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        let item = VaultItem.fixture()
        try await subject.save(item)

        try await subject.deletePermanently(id: item.id)
        let items = try await subject.items()

        XCTAssertTrue(items.isEmpty)
    }

    /// `isBiometricUnlockAvailable` requires the vault to be created and biometrics to be
    /// available on the device.
    func test_isBiometricUnlockAvailable() async {
        XCTAssertFalse(subject.isBiometricUnlockAvailable)

        userKeyStore.isBiometricUnlockAvailable = true
        XCTAssertFalse(subject.isBiometricUnlockAvailable)

        try? await subject.createVault(email: "user@example.com", password: "password123")
        XCTAssertTrue(subject.isBiometricUnlockAvailable)
    }

    /// `enableBiometricUnlock(password:)` throws `vaultLocked` when the vault hasn't been created.
    func test_enableBiometricUnlock_requiresVault() async {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.enableBiometricUnlock(password: "password123")
        }
    }

    /// `enableBiometricUnlock(password:)` throws when the password doesn't match and reports the
    /// store as unchanged.
    func test_enableBiometricUnlock_incorrectPassword() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await self.subject.enableBiometricUnlock(password: "wrong-password")
        }
        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `enableBiometricUnlock(password:)` enables biometric unlock with a matching password.
    func test_enableBiometricUnlock_success() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")

        try await subject.enableBiometricUnlock(password: "password123")

        XCTAssertTrue(subject.isBiometricUnlockEnabled)
        XCTAssertEqual(userKeyStore.enableBiometricUnlockPasswords, ["password123"])
    }

    /// `disableBiometricUnlock()` removes the biometric-protected user key.
    func test_disableBiometricUnlock() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        try await subject.enableBiometricUnlock(password: "password123")

        try subject.disableBiometricUnlock()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `unlockWithBiometrics()` unlocks the vault with the biometric-protected user key.
    func test_unlockWithBiometrics() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        try await subject.enableBiometricUnlock(password: "password123")
        await subject.lock()

        try await subject.unlockWithBiometrics()
        let items = try await subject.items()

        XCTAssertEqual(userKeyStore.biometricUserKeyCallCount, 1)
        XCTAssertTrue(items.isEmpty)
    }

    /// `emptyTrash()` permanently removes all trashed items and keeps the rest.
    func test_emptyTrash() async throws {
        try await subject.createVault(email: "user@example.com", password: "password123")
        let trashed = VaultItem.fixture(name: "Trashed Item")
        try await subject.save(trashed)
        try await subject.delete(id: trashed.id)
        let kept = VaultItem.fixture(name: "Kept Item")
        try await subject.save(kept)

        try await subject.emptyTrash()
        let items = try await subject.items()

        XCTAssertEqual(items.map(\.name), ["Kept Item"])
    }
}
