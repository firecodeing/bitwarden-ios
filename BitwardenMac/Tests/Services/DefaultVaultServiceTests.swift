import BitwardenKitMac
import BitwardenSdk
import XCTest

@testable import BitwardenMac

// MARK: - DefaultVaultServiceTests

class DefaultVaultServiceTests: BitwardenMacTestCase {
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

    /// `unlock(password:)` throws `emptyPassword` for an empty password.
    func test_unlock_emptyPassword() async {
        await assertAsyncThrows(error: VaultServiceError.emptyPassword) {
            try await subject.unlock(password: "")
        }
    }

    /// `unlock(password:)` throws when the provided password doesn't match the account's master
    /// password.
    func test_unlock_incorrectPassword() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        await subject.lock()

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await self.subject.unlock(password: "wrong-password")
        }
    }

    /// `unlock(password:)` throws `vaultLocked` when the user isn't signed in.
    func test_unlock_notSignedIn() async {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.unlock(password: "password123")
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
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.folders() }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.createFolder(named: "Work")
        }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.renameFolder(id: "1", to: "Home")
        }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.deleteFolder(id: "1")
        }
        XCTAssertEqual(cipherStore.readCallCount, 0)
    }

    /// `lock()` discards the in-memory crypto keys, requiring the vault to be unlocked again.
    func test_lock() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)

        await subject.lock()

        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.items() }
    }

    /// A saved item can be read back, decrypted by the SDK.
    func test_save_roundTrip() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        var item = VaultItem.fixture(name: "My Item", category: .login)
        item.login?.username = "user@example.com"
        item.login?.password = "hunter2"

        try await subject.save(item)
        let items = try await subject.items()

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].id, item.id)
        XCTAssertEqual(items[0].name, "My Item")
        XCTAssertEqual(items[0].login?.username, "user@example.com")
        XCTAssertEqual(items[0].login?.password, "hunter2")
    }

    /// `items()` surfaces ciphers that cannot be decrypted as placeholder items instead of failing
    /// the entire vault, mirroring the iOS app's behavior.
    func test_items_undecryptableCipherPlaceholder() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let item = VaultItem.fixture(name: "Decryptable")
        try await subject.save(item)
        var broken = CipherDetailsResponseModel.fixture()
        broken.id = "broken-cipher"
        broken.name = "not-valid-ciphertext"
        cipherStore.ciphers.append(broken)

        let items = try await subject.items()

        XCTAssertEqual(items.count, 2)
        let placeholder = try XCTUnwrap(items.first { $0.decryptionFailed })
        XCTAssertEqual(placeholder.id, "broken-cipher")
        XCTAssertEqual(placeholder.name, String(
            localized: "Cannot Decrypt",
            comment: "Name of a vault item placeholder that could not be decrypted.",
        ))
        XCTAssertTrue(items.contains { $0.name == "Decryptable" && !$0.decryptionFailed })
    }

    /// `delete(id:)` marks the item as deleted without removing it from the store.
    func test_delete_movesToTrash() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let item = VaultItem.fixture()
        try await subject.save(item)

        try await subject.delete(id: item.id)
        let items = try await subject.items()

        XCTAssertNotNil(items.first?.deletedDate)
    }

    /// `restore(id:)` removes the deleted date from a trashed item.
    func test_restore() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let item = VaultItem.fixture()
        try await subject.save(item)
        try await subject.delete(id: item.id)

        try await subject.restore(id: item.id)
        let items = try await subject.items()

        XCTAssertNil(items.first?.deletedDate)
    }

    /// `deletePermanently(id:)` removes the item from the store entirely.
    func test_deletePermanently() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let item = VaultItem.fixture()
        try await subject.save(item)

        try await subject.deletePermanently(id: item.id)
        let items = try await subject.items()

        XCTAssertTrue(items.isEmpty)
    }

    /// `emptyTrash()` permanently removes all trashed items and keeps the rest.
    func test_emptyTrash() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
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

// MARK: - DefaultVaultServiceTests.Helpers

extension DefaultVaultServiceTests {
    /// Signs in the provided service with a valid offline account, using the real SDK to generate
    /// a user key that the service can decrypt with the account password.
    ///
    /// - Parameters:
    ///   - subject: The service to sign in.
    ///   - apiClient: The mock API client backing the service.
    ///
    static func signIn(
        subject: DefaultVaultService,
        apiClient: MockAPIClient,
    ) async throws {
        try await signIn(subject: subject, apiClient: apiClient, email: "user@example.com", password: "password123")
    }

    /// Signs in the provided service with the provided credentials, using the real SDK to generate
    /// a user key that the service can decrypt with the account password.
    ///
    /// - Parameters:
    ///   - subject: The service to sign in.
    ///   - apiClient: The mock API client backing the service.
    ///   - email: The email address of the account.
    ///   - password: The master password of the account.
    ///
    static func signIn(
        subject: DefaultVaultService,
        apiClient: MockAPIClient,
        email: String,
        password: String,
    ) async throws {
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6000))
        apiClient.loginResult = await .success(.fixture(
            key: makeEncryptedUserKey(email: email, password: password),
            kdfIterations: 6000,
        ))
        try await subject.signIn(email: email, password: password, serverURL: nil)
    }

    /// Uses the real SDK to derive the encrypted user key for the provided account credentials,
    /// as the server would return from a registration.
    static func makeEncryptedUserKey(email: String, password: String) async -> String {
        let client = Client(
            tokenProvider: NoOpManagedTokens(),
            settings: ClientSettings(
                identityUrl: "https://identity.bitwarden.com",
                apiUrl: "https://api.bitwarden.com",
                userAgent: "Bitwarden Mac Tests",
                deviceType: .macOsDesktop,
                deviceIdentifier: nil,
                bitwardenClientVersion: nil,
                bitwardenPackageType: nil,
            ),
            managedSettings: ManagedSettingsBindingClient(),
        )
        let keys = await (try? client.auth().makeRegisterKeys(
            email: email,
            password: password,
            kdf: .pbkdf2(iterations: NonZeroU32(6000)),
        ))
        return keys?.encryptedUserKey ?? ""
    }
}

/// A `ClientManagedTokens` which reports no SDK-managed access token.
private final class NoOpManagedTokens: ClientManagedTokens {
    func getAccessToken() async -> String? {
        nil
    }
}
