import Foundation

@testable import BitwardenMac

// MARK: - MockAPIClient

/// A mock `APIClient` which returns configured results for each endpoint.
final class MockAPIClient: APIClient {
    // MARK: Properties

    /// The result returned by `preLogin(email:)`.
    var preLoginResult: Result<PreLoginResponseModel, Error> = .success(.fixture())

    /// The result returned by `login(email:passwordHash:)`.
    var loginResult: Result<IdentityTokenResponseModel, Error> = .success(.fixture())

    /// The result returned by `sync()`.
    var syncResult: Result<SyncResponseModel, Error> = .success(.fixture())

    /// The result returned by `accountRevisionDate()`.
    var accountRevisionDateResult: Result<Date?, Error> = .success(nil)

    /// The results returned by `createFolder(_:)`, in order.
    var createFolderResults: [Result<FolderResponseModel, Error>] = []

    /// The results returned by `updateFolder(id:folder:)`, in order.
    var updateFolderResults: [Result<FolderResponseModel, Error>] = []

    /// The result returned by `deleteFolder(id:)`, if set.
    var deleteFolderResult: Result<Void, Error> = .success(())

    /// The emails passed to `preLogin(email:)`.
    private(set) var preLoginEmails: [String] = []

    /// The arguments passed to `login(email:passwordHash:)`.
    private(set) var loginCalls: [(email: String, passwordHash: String)] = []

    /// The number of times `sync()` was called.
    private(set) var syncCallCount = 0

    /// The number of times `accountRevisionDate()` was called.
    private(set) var accountRevisionDateCallCount = 0

    /// The request models passed to `createFolder(_:)`.
    private(set) var createFolderCalls: [FolderRequestModel] = []

    /// The arguments passed to `updateFolder(id:folder:)`.
    private(set) var updateFolderCalls: [(id: String, folder: FolderRequestModel)] = []

    /// The identifiers passed to `deleteFolder(id:)`.
    private(set) var deleteFolderIds: [String] = []

    // MARK: APIClient

    func preLogin(email: String) async throws -> PreLoginResponseModel {
        preLoginEmails.append(email)
        return try preLoginResult.get()
    }

    func login(email: String, passwordHash: String) async throws -> IdentityTokenResponseModel {
        loginCalls.append((email, passwordHash))
        return try loginResult.get()
    }

    func sync() async throws -> SyncResponseModel {
        syncCallCount += 1
        return try syncResult.get()
    }

    func accountRevisionDate() async throws -> Date? {
        accountRevisionDateCallCount += 1
        return try accountRevisionDateResult.get()
    }

    func createFolder(_ folder: FolderRequestModel) async throws -> FolderResponseModel {
        createFolderCalls.append(folder)
        guard !createFolderResults.isEmpty else {
            return FolderResponseModel.fixture(name: folder.name)
        }
        return try createFolderResults.removeFirst().get()
    }

    func updateFolder(id: String, folder: FolderRequestModel) async throws -> FolderResponseModel {
        updateFolderCalls.append((id, folder))
        guard !updateFolderResults.isEmpty else {
            return FolderResponseModel.fixture(id: id, name: folder.name)
        }
        return try updateFolderResults.removeFirst().get()
    }

    func deleteFolder(id: String) async throws {
        deleteFolderIds.append(id)
        return try deleteFolderResult.get()
    }
}

// MARK: - MockSessionStore

/// A mock `SessionStore` which keeps the session in memory.
final class MockSessionStore: SessionStore {
    /// The current session.
    var session: Session?

    /// The sessions passed to `save(_:)`.
    private(set) var savedSessions: [Session] = []

    /// The number of times `clear()` was called.
    private(set) var clearCallCount = 0

    /// The error returned by `save(_:)` and `clear()`, if set.
    var error: Error?

    func save(_ session: Session) throws {
        if let error { throw error }
        savedSessions.append(session)
        self.session = session
    }

    func clear() throws {
        if let error { throw error }
        clearCallCount += 1
        session = nil
    }
}
