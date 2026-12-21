import XCTest

@testable import BitwardenMac

// MARK: - DefaultVaultServiceFolderTests

class DefaultVaultServiceFolderTests: BitwardenMacTestCase {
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

    /// `folders()` decrypts the stored folders' names with the SDK.
    func test_folders_decryptsNames() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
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
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)

        let id = try await subject.createFolder(named: "Work")

        XCTAssertEqual(id, "folder-1")
        XCTAssertEqual(apiClient.createFolderCalls.count, 1)
        XCTAssertNotEqual(apiClient.createFolderCalls[0].name, "Work")
        XCTAssertEqual(folderStore.folders.first?.id, "folder-1")
        XCTAssertEqual(folderStore.folders.first?.name, apiClient.createFolderCalls[0].name)
    }

    /// `renameFolder(id:to:)` re-encrypts the folder name and stores the update.
    func test_renameFolder() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        let id = try await subject.createFolder(named: "Work")

        try await subject.renameFolder(id: id, to: "Home")

        let folders = try await subject.folders()
        XCTAssertEqual(folders.map(\.name), ["Home"])
    }

    /// `renameFolder(id:to:)` pushes the rename to the server when signed in.
    func test_renameFolder_signedIn() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        folderStore.folders = [.fixture(id: "folder-1")]

        try await subject.renameFolder(id: "folder-1", to: "Home")

        XCTAssertEqual(apiClient.updateFolderCalls.count, 1)
        XCTAssertEqual(apiClient.updateFolderCalls[0].id, "folder-1")
        XCTAssertEqual(folderStore.folders.first?.id, "folder-1")
    }

    /// `deleteFolder(id:)` deletes the folder on the server, removes the cached folder, and
    /// clears the folder assignment of its items, mirroring the server's behavior.
    func test_deleteFolder_signedIn() async throws {
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
        var cipher = CipherDetailsResponseModel.fixture()
        cipher.id = "cipher-1"
        cipher.folderId = "folder-1"
        cipherStore.ciphers = [cipher]
        folderStore.folders = [.fixture(id: "folder-1")]

        try await subject.deleteFolder(id: "folder-1")

        XCTAssertEqual(apiClient.deleteFolderIds, ["folder-1"])
        XCTAssertTrue(folderStore.folders.isEmpty)
        XCTAssertNil(cipherStore.ciphers.first?.folderId)
    }
}
