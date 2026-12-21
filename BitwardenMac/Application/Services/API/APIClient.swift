import BitwardenSdk
import Foundation
import Networking

// MARK: - APIClient

/// A protocol for a service used by the app to make Bitwarden API and identity requests.
protocol APIClient: AnyObject {
    /// Gets the KDF configuration for a user's account before logging in.
    ///
    /// - Parameter email: The email address of the user.
    /// - Returns: The KDF configuration for the account.
    ///
    func preLogin(email: String) async throws -> PreLoginResponseModel

    /// Logs a user in with the hashed master password, returning the account's tokens and
    /// cryptographic keys.
    ///
    /// - Parameters:
    ///   - email: The email address of the user.
    ///   - passwordHash: The user's master password hashed for server authorization.
    /// - Returns: The identity token response containing the account's tokens and keys.
    ///
    func login(email: String, passwordHash: String) async throws -> IdentityTokenResponseModel

    /// Fetches the signed-in user's vault data from the server.
    ///
    /// - Returns: The user's vault data.
    ///
    func sync() async throws -> SyncResponseModel

    /// Fetches the account's last revision date, used to skip full syncs when the account has
    /// not changed since the last sync, mirroring the iOS app's `needsSync` check.
    ///
    /// - Returns: The account's last revision date, or `nil` when it cannot be determined.
    ///
    func accountRevisionDate() async throws -> Date?

    /// Creates a new cipher on the server for the signed-in user.
    ///
    /// - Parameter cipher: The SDK cipher to create on the server.
    /// - Returns: The cipher as returned by the server.
    ///
    func createCipher(_ cipher: BitwardenSdk.Cipher) async throws -> CipherDetailsResponseModel

    /// Creates a folder for the signed-in user.
    ///
    /// - Parameter folder: The request model for the folder to create.
    /// - Returns: The folder as returned by the server.
    ///
    func createFolder(_ folder: FolderRequestModel) async throws -> FolderResponseModel

    /// Updates a folder for the signed-in user.
    ///
    /// - Parameters:
    ///   - id: The identifier of the folder to update.
    ///   - folder: The request model for the folder's new value.
    /// - Returns: The folder as returned by the server.
    ///
    func updateFolder(id: String, folder: FolderRequestModel) async throws -> FolderResponseModel

    /// Deletes a folder for the signed-in user.
    ///
    /// - Parameter id: The identifier of the folder to delete.
    ///
    func deleteFolder(id: String) async throws
}

// MARK: - DefaultAPIClient

/// The default `APIClient` implementation, which uses the shared `Networking` framework's
/// `HTTPService` stack in the same way as the iOS app's `APIService`.
final class DefaultAPIClient: APIClient {
    // MARK: Properties

    /// The API service that is used for authenticated requests.
    private let apiService: HTTPService

    /// The API service that is used for general unauthenticated requests.
    private let apiUnauthenticatedService: HTTPService

    /// The API service used for user identity requests.
    private let identityService: HTTPService

    /// A unique identifier for this device installation, which is sent with identity requests.
    private let deviceIdentifier: String

    // MARK: Initialization

    /// Initializes an `APIClient`.
    ///
    /// - Parameters:
    ///   - apiUrl: The base URL of the Bitwarden API.
    ///   - identityUrl: The base URL of the Bitwarden identity service.
    ///   - sessionStore: The store which persists the authenticated session.
    ///   - client: The underlying `HTTPClient` that performs the network requests.
    ///   - userDefaults: The user defaults used to persist the device identifier.
    ///
    init(
        apiUrl: URL = URL(string: "https://api.bitwarden.com")!,
        identityUrl: URL = URL(string: "https://identity.bitwarden.com")!,
        sessionStore: SessionStore,
        client: HTTPClient = URLSession.shared,
        userDefaults: UserDefaults = .standard,
    ) {
        let tokenProvider = SessionTokenProvider(
            identityUrl: identityUrl,
            sessionStore: sessionStore,
        )
        apiService = HTTPService(
            baseURL: apiUrl,
            client: client,
            responseHandlers: [ResponseValidationHandler()],
            tokenProvider: tokenProvider,
        )
        apiUnauthenticatedService = HTTPService(
            baseURL: apiUrl,
            client: client,
            responseHandlers: [ResponseValidationHandler()],
        )
        identityService = HTTPService(
            baseURL: identityUrl,
            client: client,
            responseHandlers: [ResponseValidationHandler()],
        )
        deviceIdentifier = DefaultAPIClient.getOrCreateDeviceIdentifier(userDefaults: userDefaults)
    }

    // MARK: Type Methods

    /// Returns the device identifier, creating and persisting one if necessary. This mirrors the
    /// iOS app's `AppIDService.getOrCreateAppID()`.
    private static func getOrCreateDeviceIdentifier(userDefaults: UserDefaults) -> String {
        if let identifier = userDefaults.string(forKey: "deviceIdentifier") {
            return identifier
        }
        let identifier = UUID().uuidString
        userDefaults.set(identifier, forKey: "deviceIdentifier")
        return identifier
    }

    // MARK: APIClient

    /// Sends the pre-login request to the identity service, matching the iOS app's
    /// `AccountAPIService.preLogin` and the Bitwarden server's identity routes.
    func preLogin(email: String) async throws -> PreLoginResponseModel {
        try await identityService.send(
            PreLoginRequest(requestModel: PreLoginRequestModel(email: email)),
        )
    }

    func login(email: String, passwordHash: String) async throws -> IdentityTokenResponseModel {
        try await identityService.send(
            IdentityTokenRequest(
                requestModel: IdentityTokenRequestModel(
                    authenticationMethod: .password(username: email, password: passwordHash),
                    deviceInfo: DeviceInfo(
                        identifier: deviceIdentifier,
                        name: Host.current().localizedName ?? "Mac",
                    ),
                ),
            ),
        )
    }

    func sync() async throws -> SyncResponseModel {
        try await apiService.send(SyncRequest())
    }

    func accountRevisionDate() async throws -> Date? {
        let response = try await apiService.send(AccountRevisionDateRequest())
        return response.date
    }

    func createCipher(_ cipher: BitwardenSdk.Cipher) async throws -> CipherDetailsResponseModel {
        try await apiService.send(AddCipherRequest(cipher: cipher))
    }

    func createFolder(_ folder: FolderRequestModel) async throws -> FolderResponseModel {
        try await apiService.send(CreateFolderRequest(requestModel: folder))
    }

    func updateFolder(id: String, folder: FolderRequestModel) async throws -> FolderResponseModel {
        try await apiService.send(UpdateFolderRequest(id: id, requestModel: folder))
    }

    func deleteFolder(id: String) async throws {
        _ = try await apiService.send(DeleteFolderRequest(id: id))
    }
}

// MARK: - RefreshTokenRequestModel

/// The request body for refreshing an access token with a refresh token.
struct RefreshTokenRequestModel: FormURLEncodedRequestBody {
    // MARK: Properties

    /// The refresh token used to acquire a new access token.
    let refreshToken: String

    var values: [URLQueryItem] {
        [
            URLQueryItem(name: "grant_type", value: "refresh_token"),
            URLQueryItem(name: "refresh_token", value: refreshToken),
            URLQueryItem(name: "scope", value: "api offline_access"),
            URLQueryItem(name: "client_id", value: Constants.clientType),
        ]
    }
}

// MARK: - RefreshTokenRequest

/// A request to refresh an access token using a refresh token.
struct RefreshTokenRequest: Request {
    // MARK: Types

    typealias Response = IdentityTokenResponseModel

    // MARK: Properties

    /// The body of the request.
    var body: RefreshTokenRequestModel? {
        requestModel
    }

    /// The HTTP method for this request.
    let method = HTTPMethod.post

    /// The URL path for this request.
    let path = "/connect/token"

    /// The request details to include in the body of the request.
    let requestModel: RefreshTokenRequestModel
}

// MARK: - SessionTokenProvider

/// A `TokenProvider` that returns the signed-in session's access token and refreshes it using the
/// identity service when necessary.
final class SessionTokenProvider: TokenProvider, @unchecked Sendable {
    // MARK: Properties

    /// The base URL of the Bitwarden identity service.
    private let identityUrl: URL

    /// The store which persists the authenticated session.
    private let sessionStore: SessionStore

    // MARK: Initialization

    /// Initializes a `SessionTokenProvider`.
    ///
    /// - Parameters:
    ///   - identityUrl: The base URL of the Bitwarden identity service.
    ///   - sessionStore: The store which persists the authenticated session.
    ///
    init(identityUrl: URL, sessionStore: SessionStore) {
        self.identityUrl = identityUrl
        self.sessionStore = sessionStore
    }

    // MARK: TokenProvider

    func getToken() async throws -> String {
        guard let session = sessionStore.session else {
            throw VaultServiceError.vaultLocked
        }
        return session.accessToken
    }

    func refreshToken() async throws -> String {
        guard let session = sessionStore.session else {
            throw VaultServiceError.vaultLocked
        }
        let response = try await HTTPService(baseURL: identityUrl, responseHandlers: [ResponseValidationHandler()])
            .send(RefreshTokenRequest(requestModel: RefreshTokenRequestModel(refreshToken: session.refreshToken)))
        var updatedSession = session
        updatedSession.accessToken = response.accessToken
        updatedSession.refreshToken = response.refreshToken
        updatedSession.expiresAt = Date().addingTimeInterval(TimeInterval(response.expiresIn))
        try sessionStore.save(updatedSession)
        return response.accessToken
    }
}
