import BitwardenKitMac
import XCTest

@testable import BitwardenMac

// MARK: - DefaultVaultServiceAccountTests

class DefaultVaultServiceAccountTests: BitwardenMacTestCase {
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
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6000))
        apiClient.loginResult = await .success(.fixture(
            key: DefaultVaultServiceTests.makeEncryptedUserKey(email: email, password: password),
            kdfIterations: 6000,
        ))

        try await subject.signIn(email: email, password: password, serverURL: nil)

        XCTAssertEqual(apiClient.preLoginEmails, [email])
        XCTAssertEqual(apiClient.loginCalls.count, 1)
        XCTAssertEqual(apiClient.loginCalls[0].email, email)
        XCTAssertFalse(apiClient.loginCalls[0].passwordHash.isEmpty)
        // The session is saved once at sign-in and again after the sync records the last sync
        // date and security stamp.
        XCTAssertEqual(sessionStore.savedSessions.count, 2)
        XCTAssertEqual(sessionStore.savedSessions[0].email, email)
        XCTAssertNotNil(sessionStore.savedSessions[1].lastSyncDate)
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
            userKeyStore: userKeyStore,
            cipherStore: cipherStore,
            folderStore: folderStore,
            apiClient: apiClient,
            sessionStore: sessionStore,
            environmentStateService: environmentStateService,
        )
        let serverURL = URL(string: "https://vault.example.com")!
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6000))
        apiClient.loginResult = await .success(.fixture(
            key: DefaultVaultServiceTests.makeEncryptedUserKey(email: "user@example.com", password: "password123"),
            kdfIterations: 6000,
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
        try await DefaultVaultServiceTests.signIn(subject: subject, apiClient: apiClient)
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

    /// `signIn(email:password:serverURL:)` throws a descriptive `serverError` when the pre-login
    /// request fails with an unrecognized error response body.
    func test_signIn_preLoginUnrecognizedErrorResponse() async {
        apiClient.preLoginResult = .failure(ResponseValidationError(
            response: MockHTTPClient.response(statusCode: 404, json: """
            {"error":{"code":404,"description":"The requested resource could not be found.","reason":"Not Found"}}
            """),
        ))

        await assertAsyncThrows(error: VaultServiceError.serverError(String(
            localized: "The server returned an unexpected response (HTTP 404).",
            comment: "Message for an API response with an unrecognized error body.",
        ))) {
            try await self.subject.signIn(email: "user@example.com", password: "password123", serverURL: nil)
        }
        XCTAssertTrue(apiClient.loginCalls.isEmpty)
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

    /// `signIn(email:password:serverURL:)` throws `invalidCredentials` when the login request fails with
    /// an unhandled identity error.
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
        apiClient.preLoginResult = .success(.fixture(kdfIterations: 6000))
        apiClient.loginResult = .success(.fixture(kdfIterations: 6000))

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
}
