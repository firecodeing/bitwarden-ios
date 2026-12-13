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
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.createFolder(named: "Work") }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.renameFolder(id: "1", to: "Home") }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) { try await self.subject.deleteFolder(id: "1") }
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

    /// `isBiometricUnlockAvailable` requires the user to be signed in and biometrics to be
    /// available on the device.
    func test_isBiometricUnlockAvailable() async {
        XCTAssertFalse(subject.isBiometricUnlockAvailable)

        userKeyStore.isBiometricUnlockAvailable = true
        XCTAssertFalse(subject.isBiometricUnlockAvailable)

        try? await Self.signIn(subject: subject, apiClient: apiClient)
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
        try await Self.signIn(subject: subject, apiClient: apiClient)
        await subject.lock()

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await self.subject.enableBiometricUnlock(password: "wrong-password")
        }
        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `enableBiometricUnlock(password:)` stores the account's decrypted user key in the
    /// biometric-protected store.
    func test_enableBiometricUnlock_success() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)

        try await subject.enableBiometricUnlock(password: "password123")

        XCTAssertTrue(subject.isBiometricUnlockEnabled)
        XCTAssertEqual(userKeyStore.storedBiometricKeys.count, 1)
        XCTAssertFalse(userKeyStore.storedBiometricKeys[0].isEmpty)
    }

    /// `disableBiometricUnlock()` removes the biometric-protected user key.
    func test_disableBiometricUnlock() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        try await subject.enableBiometricUnlock(password: "password123")

        try subject.disableBiometricUnlock()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
    }

    /// `unlockWithBiometrics()` unlocks the vault with the biometric-protected user key.
    func test_unlockWithBiometrics() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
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
        try await Self.signIn(subject: subject, apiClient: apiClient)
        try await subject.enableBiometricUnlock(password: "password123")
        XCTAssertTrue(subject.isBiometricUnlockEnabled)

        try await subject.signOut()

        XCTAssertFalse(subject.isBiometricUnlockEnabled)
        XCTAssertEqual(userKeyStore.removeAllCallCount, 1)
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

    // MARK: Account Tests

    /// `signIn(email:password:serverURL:)` throws `emptyPassword` for an empty password and doesn't make any
    /// API calls.
    func test_signIn_emptyPassword() async {
        await assertAsyncThrows(error: VaultServiceError.emptyPassword) {
            try await self.subject.signIn(email: "user@example.com", password: "", serverURL: nil)
        }
        XCTAssertTrue(apiClient.preLoginEmails.isEmpty)
        XCTAssertTrue(apiClient.loginCalls.isEmpty)
    }

    /// `signIn(email:password:serverURL:)` hashes the master password with the server's KDF configuration,
    /// decrypts the user key from the login response, saves the session, and syncs the vault.
    func test_signIn_success() async throws {
        let email = "user@example.com"
        let password = "password123"
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6_000))
        apiClient.loginResult = .success(.fixture(
            key: await Self.makeEncryptedUserKey(email: email, password: password),
            kdfIterations: 6_000,
        ))

        try await subject.signIn(email: email, password: password, serverURL: nil)

        XCTAssertEqual(apiClient.preLoginEmails, [email])
        XCTAssertEqual(apiClient.loginCalls.count, 1)
        XCTAssertEqual(apiClient.loginCalls[0].email, email)
        XCTAssertFalse(apiClient.loginCalls[0].passwordHash.isEmpty)
        XCTAssertEqual(sessionStore.savedSessions.count, 1)
        XCTAssertEqual(sessionStore.savedSessions[0].email, email)
        XCTAssertTrue(subject.isSignedIn)
        XCTAssertEqual(subject.accountEmail, email)
        XCTAssertEqual(apiClient.syncCallCount, 1)
    }

    /// `signIn(email:password:serverURL:)` persists the self-hosted server's URLs and reports its
    /// host as the app's server.
    func test_signIn_serverURL() async throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let environmentStateService = DefaultEnvironmentStateService(defaults: defaults)
        let subject = DefaultVaultService(
            apiClient: apiClient,
            sessionStore: sessionStore,
            environmentStateService: environmentStateService,
        )
        let serverURL = URL(string: "https://vault.example.com")!
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6_000))
        apiClient.loginResult = .success(.fixture(
            key: await Self.makeEncryptedUserKey(email: "user@example.com", password: "password123"),
            kdfIterations: 6_000,
        ))

        try await subject.signIn(email: "user@example.com", password: "password123", serverURL: serverURL)

        XCTAssertEqual(environmentStateService.storedEnvironmentURLs?.base, serverURL)
        XCTAssertEqual(subject.serverHost, "vault.example.com")
    }

    /// A service initialized with persisted self-hosted URLs reports the custom server's host.
    func test_init_storedEnvironmentURLs() async throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let environmentStateService = DefaultEnvironmentStateService(defaults: defaults)
        await environmentStateService.setPreAuthEnvironmentURLs(
            EnvironmentURLData(base: URL(string: "https://vault.example.com")!),
        )

        let subject = DefaultVaultService(
            sessionStore: sessionStore,
            environmentStateService: environmentStateService,
        )

        XCTAssertEqual(subject.serverHost, "vault.example.com")
    }

    /// After signing in, the vault can be locked and unlocked with the account's master password.
    func test_signIn_unlockAfterSignIn() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        await subject.lock()

        try await subject.unlock(password: "password123")
        let items = try await subject.items()

        XCTAssertTrue(items.isEmpty)
    }

    /// `signIn(email:password:serverURL:)` throws `serverError` when the pre-login request fails with a
    /// server error.
    func test_signIn_preLoginServerError() async {
        apiClient.preLoginResult = .failure(ServerError.error(errorResponse: ErrorResponseModel(
            validationErrors: nil,
            message: "An unexpected error has occurred.",
        )))

        await assertAsyncThrows(error: VaultServiceError.serverError("An unexpected error has occurred.")) {
            try await self.subject.signIn(email: "user@example.com", password: "password123", serverURL: nil)
        }
        XCTAssertTrue(apiClient.loginCalls.isEmpty)
    }

    /// `signIn(email:password:serverURL:)` throws `networkUnavailable` when the pre-login request fails with
    /// a network error.
    func test_signIn_preLoginNetworkError() async {
        apiClient.preLoginResult = .failure(URLError(.notConnectedToInternet))

        await assertAsyncThrows(error: VaultServiceError.networkUnavailable) {
            try await self.subject.signIn(email: "user@example.com", password: "password123", serverURL: nil)
        }
    }

    /// `signIn(email:password:serverURL:)` throws `twoFactorRequired` when the login request requires
    /// two-factor authentication.
    func test_signIn_twoFactorRequired() async {
        apiClient.loginResult = .failure(IdentityTokenRequestError.twoFactorRequired)

        await assertAsyncThrows(error: VaultServiceError.twoFactorRequired) {
            try await self.subject.signIn(email: "user@example.com", password: "password123", serverURL: nil)
        }
        XCTAssertTrue(sessionStore.savedSessions.isEmpty)
    }

    /// `signIn(email:password:serverURL:)` throws `invalidCredentials` when the login request fails with an
    /// unhandled identity error.
    func test_signIn_invalidCredentials() async {
        apiClient.loginResult = .failure(IdentityTokenRequestError.newDeviceNotVerified)

        await assertAsyncThrows(error: VaultServiceError.invalidCredentials) {
            try await self.subject.signIn(email: "user@example.com", password: "password123", serverURL: nil)
        }
    }

    /// `signIn(email:password:serverURL:)` throws `serverError` when the login response is missing the user
    /// key.
    func test_signIn_missingUserKey() async {
        apiClient.loginResult = .success(.fixture(key: nil))

        await assertAsyncThrows(error: VaultServiceError.serverError(String(
            localized: "The account response did not include the vault keys.",
            comment: "Message for a login response missing the user key.",
        ))) {
            try await self.subject.signIn(email: "user@example.com", password: "password123", serverURL: nil)
        }
        XCTAssertTrue(sessionStore.savedSessions.isEmpty)
    }

    /// `signIn(email:password:serverURL:)` throws `incorrectPassword` when the provided password doesn't
    /// decrypt the user key from the login response.
    func test_signIn_incorrectPassword() async {
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6_000))
        apiClient.loginResult = .success(.fixture(kdfIterations: 6_000))

        await assertAsyncThrows(error: VaultServiceError.incorrectPassword) {
            try await self.subject.signIn(email: "user@example.com", password: "wrong-password", serverURL: nil)
        }
        XCTAssertTrue(sessionStore.savedSessions.isEmpty)
    }

    /// `signOut()` clears the session and removes the account's ciphers.
    func test_signOut() async throws {
        sessionStore.session = .fixture()
        cipherStore.ciphers = [.fixture()]
        folderStore.folders = [.fixture()]

        try await subject.signOut()

        XCTAssertEqual(sessionStore.clearCallCount, 1)
        XCTAssertNil(sessionStore.session)
        XCTAssertFalse(subject.isSignedIn)
        XCTAssertEqual(cipherStore.writtenCiphers.last, [])
        XCTAssertEqual(folderStore.writtenFolders.last, [])
    }

    /// `signOut()` does nothing when the user isn't signed in.
    func test_signOut_notSignedIn() async throws {
        try await subject.signOut()

        XCTAssertEqual(sessionStore.clearCallCount, 0)
    }

    /// `sync()` merges the server's ciphers into the stored ciphers, replacing ciphers with the
    /// same identifier and keeping local-only ciphers.
    func test_sync_mergesServerCiphers() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let localCipher = StoredCipher.fixture(name: "2.Local|AAA=")
        cipherStore.ciphers = [localCipher]
        let serverReplacement = CipherDetailsResponseModel.fixture(
            id: localCipher.id ?? "",
            name: "2.Replacement|AAA=",
        )
        let serverNew = CipherDetailsResponseModel.fixture(id: "server-new", name: "2.New|AAA=")
        apiClient.syncResult = .success(.fixture(ciphers: [serverReplacement, serverNew]))

        try await subject.sync()

        let merged = try XCTUnwrap(cipherStore.writtenCiphers.last)
        XCTAssertEqual(merged.map(\.id), [localCipher.id, serverNew.id])
        XCTAssertEqual(merged[0].name, serverReplacement.name)
        XCTAssertEqual(merged[1].name, serverNew.name)
    }

    /// `sync()` throws `vaultLocked` when the user isn't signed in.
    func test_sync_notSignedIn() async throws {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.sync()
        }
        XCTAssertEqual(apiClient.syncCallCount, 0)
    }

    /// `sync()` throws `networkUnavailable` when the sync request fails with a network error.
    func test_sync_networkError() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        apiClient.syncResult = .failure(URLError(.timedOut))

        await assertAsyncThrows(error: VaultServiceError.networkUnavailable) {
            try await self.subject.sync()
        }
    }

    /// `merging(server:into:)` replaces stored ciphers with the same identifier, appends new
    /// ciphers, and skips server ciphers without an identifier.
    func test_merging() {
        let local1 = StoredCipher.fixture(name: "2.Local1|AAA=")
        var local2 = StoredCipher.fixture(name: "2.Local2|AAA=")
        local2.id = "2"
        var serverReplacement = StoredCipher.fixture(name: "2.Replacement|AAA=")
        serverReplacement.id = local1.id
        var serverNoId = StoredCipher.fixture(name: "2.NoId|AAA=")
        serverNoId.id = nil

        let merged = DefaultVaultService.merging(
            server: [serverReplacement, serverNoId],
            into: [local1, local2],
        )

        XCTAssertEqual(merged.map(\.id), [local1.id, "2"])
        XCTAssertEqual(merged[0].name, "2.Replacement|AAA=")
    }

    // MARK: Folders

    /// `folders()` decrypts the stored folders' names with the SDK.
    func test_folders_decryptsNames() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        try await subject.createFolder(named: "Work")

        let folders = try await subject.folders()

        XCTAssertEqual(folders.count, 1)
        XCTAssertEqual(folders[0].name, "Work")
    }

    /// Folder operations throw `vaultLocked` before the vault has been unlocked.
    func test_folderOperations_throwWhenLocked() async {
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            _ = try await self.subject.createFolder(named: "Work")
        }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.renameFolder(id: "folder-1", to: "Home")
        }
        await assertAsyncThrows(error: VaultServiceError.vaultLocked) {
            try await self.subject.deleteFolder(id: "folder-1")
        }
        XCTAssertTrue(apiClient.createFolderCalls.isEmpty)
        XCTAssertTrue(apiClient.updateFolderCalls.isEmpty)
        XCTAssertTrue(apiClient.deleteFolderIds.isEmpty)
    }

    /// `createFolder(named:)` pushes the folder to the server and stores the server-assigned
    /// folder.
    func test_createFolder_signedIn() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)

        let id = try await subject.createFolder(named: "Work")

        XCTAssertEqual(id, "folder-1")
        XCTAssertEqual(apiClient.createFolderCalls.count, 1)
        XCTAssertNotEqual(apiClient.createFolderCalls[0].name, "Work")
        XCTAssertEqual(folderStore.folders.first?.id, "folder-1")
        XCTAssertEqual(folderStore.folders.first?.name, apiClient.createFolderCalls[0].name)
    }

    /// `renameFolder(id:to:)` re-encrypts the folder name and stores the update.
    func test_renameFolder() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let id = try await subject.createFolder(named: "Work")

        try await subject.renameFolder(id: id, to: "Home")

        let folders = try await subject.folders()
        XCTAssertEqual(folders.map(\.name), ["Home"])
    }

    /// `renameFolder(id:to:)` pushes the rename to the server when signed in.
    func test_renameFolder_signedIn() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        folderStore.folders = [.fixture(id: "folder-1")]

        try await subject.renameFolder(id: "folder-1", to: "Home")

        XCTAssertEqual(apiClient.updateFolderCalls.count, 1)
        XCTAssertEqual(apiClient.updateFolderCalls[0].id, "folder-1")
        XCTAssertEqual(folderStore.folders.first?.id, "folder-1")
    }

    /// `deleteFolder(id:)` deletes the folder on the server, removes the cached folder, and
    /// clears the folder assignment of its items, mirroring the server's behavior.
    func test_deleteFolder_signedIn() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        var cipher = StoredCipher.fixture()
        cipher.id = "cipher-1"
        cipher.folderId = "folder-1"
        cipherStore.ciphers = [cipher]
        folderStore.folders = [.fixture(id: "folder-1")]

        try await subject.deleteFolder(id: "folder-1")

        XCTAssertEqual(apiClient.deleteFolderIds, ["folder-1"])
        XCTAssertTrue(folderStore.folders.isEmpty)
        XCTAssertNil(cipherStore.ciphers.first?.folderId)
    }

    /// `sync()` merges the server's folders into the stored folders, replacing folders with the
    /// same identifier and keeping local-only folders.
    func test_sync_mergesServerFolders() async throws {
        try await Self.signIn(subject: subject, apiClient: apiClient)
        let localFolder = StoredFolder.fixture(id: "folder-local")
        folderStore.folders = [localFolder]
        apiClient.syncResult = .success(.fixture(folders: [
            .fixture(id: "folder-local", name: "2.Replacement|AAA="),
            .fixture(id: "folder-new", name: "2.New|AAA="),
        ]))

        try await subject.sync()

        let merged = try XCTUnwrap(folderStore.writtenFolders.last)
        XCTAssertEqual(merged.map(\.id), ["folder-local", "folder-new"])
        XCTAssertEqual(merged[0].name, "2.Replacement|AAA=")
    }

    /// `merging(folders:into:)` replaces stored folders with the same identifier, appends new
    /// folders, and skips server folders without an identifier.
    func test_mergingFolders() {
        let local1 = StoredFolder.fixture(id: "1")
        let local2 = StoredFolder.fixture(id: "2")
        let serverReplacement = StoredFolder.fixture(id: "1", name: "2.Replacement|AAA=")
        let serverNoId = StoredFolder.fixture(id: nil)

        let merged = DefaultVaultService.merging(
            folders: [serverReplacement, serverNoId],
            into: [local1, local2],
        )

        XCTAssertEqual(merged.map(\.id), ["1", "2"])
        XCTAssertEqual(merged[0].name, "2.Replacement|AAA=")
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
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6_000))
        apiClient.loginResult = .success(.fixture(
            key: await makeEncryptedUserKey(email: email, password: password),
            kdfIterations: 6_000,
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
        let keys = (try? await client.auth().makeRegisterKeys(
            email: email,
            password: password,
            kdf: .pbkdf2(iterations: NonZeroU32(6_000)),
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
