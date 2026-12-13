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

    /// The emails passed to `preLogin(email:)`.
    private(set) var preLoginEmails: [String] = []

    /// The arguments passed to `login(email:passwordHash:)`.
    private(set) var loginCalls: [(email: String, passwordHash: String)] = []

    /// The number of times `sync()` was called.
    private(set) var syncCallCount = 0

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
