import XCTest

@testable import BitwardenMac

// MARK: - DefaultVaultServiceSyncTests

class DefaultVaultServiceSyncTests: BitwardenMacTestCase {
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

    /// `sync()` merges the server's ciphers into the stored ciphers, replacing ciphers with the
    /// same identifier and keeping local-only ciphers.
    func test_sync_mergesServerCiphers() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        let localCipher = CipherDetailsResponseModel.fixture(name: "2.Local|AAA=")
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
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        apiClient.syncResult = .failure(URLError(.timedOut))

        await assertAsyncThrows(error: VaultServiceError.networkUnavailable) {
            try await self.subject.sync()
        }
    }

    /// `merging(server:into:)` replaces stored ciphers with the same identifier, appends new
    /// ciphers, and skips server ciphers without an identifier.
    func test_merging() {
        let local1 = CipherDetailsResponseModel.fixture(name: "2.Local1|AAA=")
        var local2 = CipherDetailsResponseModel.fixture(name: "2.Local2|AAA=")
        local2.id = "2"
        var serverReplacement = CipherDetailsResponseModel.fixture(name: "2.Replacement|AAA=")
        serverReplacement.id = local1.id
        var serverNoId = CipherDetailsResponseModel.fixture(name: "2.NoId|AAA=")
        serverNoId.id = nil

        let merged = DefaultVaultService.merging(
            server: [serverReplacement, serverNoId],
            into: [local1, local2],
        )

        XCTAssertEqual(merged.map(\.id), [local1.id, "2"])
        XCTAssertEqual(merged[0].name, "2.Replacement|AAA=")
    }

    /// `sync()` merges the server's folders into the stored folders, replacing folders with the
    /// same identifier and keeping local-only folders.
    func test_sync_mergesServerFolders() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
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

    /// `sync()` surfaces unexpected API errors as a descriptive `serverError` instead of letting
    /// them become a generic failure in the UI.
    func test_sync_unexpectedError() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        apiClient.syncResult = .failure(TestError())

        await assertAsyncThrows(error: VaultServiceError.serverError("Unexpected sync response.")) {
            try await self.subject.sync()
        }
    }

    /// `sync()` skips the full sync when the account has not been revised since the last sync,
    /// mirroring the iOS app's `needsSync` check.
    func test_sync_skippedWhenAccountNotRevised() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        XCTAssertEqual(apiClient.syncCallCount, 1)

        apiClient.accountRevisionDateResult = .success(Date(timeIntervalSince1970: 1))

        try await subject.sync()

        XCTAssertEqual(apiClient.syncCallCount, 1)
    }

    /// `sync()` performs the full sync when the account was revised after the last sync.
    func test_sync_performedWhenAccountRevised() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)

        apiClient.accountRevisionDateResult = .success(Date.distantFuture)

        try await subject.sync()

        XCTAssertEqual(apiClient.syncCallCount, 2)
    }

    /// `sync()` falls back to a full sync when the revision date check fails.
    func test_sync_fullSyncWhenRevisionCheckFails() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)

        apiClient.accountRevisionDateResult = .failure(URLError(.notConnectedToInternet))

        try await subject.sync()

        XCTAssertEqual(apiClient.syncCallCount, 2)
    }

    /// `sync()` throws a descriptive `serverError` when the account's security stamp changed,
    /// mirroring the iOS app's security stamp check.
    func test_sync_securityStampChanged() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        sessionStore.session?.securityStamp = "old-stamp"
        apiClient.syncResult = .success(SyncResponseModel(
            ciphers: [],
            folders: [],
            profile: ProfileResponseModel(email: nil, premium: false, securityStamp: "new-stamp", id: "user-id"),
        ))

        await assertAsyncThrows(error: VaultServiceError.serverError(String(
            localized: "Your account's security stamp changed. Please sign in again.",
            comment: "Message shown when the account security stamp changes during sync.",
        ))) {
            try await self.subject.sync()
        }
    }

    /// `sync()` describes decoding failures with the coding path of the missing field.
    func test_sync_decodingError() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        do {
            _ = try JSONDecoder().decode(SyncResponseModel.self, from: Data(#"{"ciphers":[]}"#.utf8))
            XCTFail("Expected decoding to fail.")
            return
        } catch {
            apiClient.syncResult = .failure(error)
        }

        do {
            try await subject.sync()
            XCTFail("Expected sync to throw.")
        } catch let error as VaultServiceError {
            guard case let .serverError(message) = error else {
                return XCTFail("Expected serverError, got \(error).")
            }
            XCTAssertTrue(message.contains("folders"), "Message should name the missing field: \(message)")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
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

/// A test error with a known localized description.
private struct TestError: Error, LocalizedError {
    var errorDescription: String? {
        "Unexpected sync response."
    }
}
