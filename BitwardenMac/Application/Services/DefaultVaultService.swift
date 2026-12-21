import BitwardenKitMac
import BitwardenSdk
import Foundation

/// The default `VaultService` implementation, which delegates all cryptographic operations to the
/// Bitwarden SDK and persists only SDK-encrypted output.
final class DefaultVaultService: VaultService {
    // MARK: Type Properties

    /// A syntactically valid placeholder for the encrypted account private key. The vault
    /// performs only symmetric cryptography for the user key alone; the SDK logs a warning and
    /// continues when this placeholder cannot be unwrapped.
    static let placeholderPrivateKey = [
        "2.AAAAAAAAAAAAAAAAAAAAAA==|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=|",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
    ].joined()

    /// The identifier the SDK requires in order to initialize per-user cryptographic state for
    /// the app's single account.
    static let localUserId = "00000000-0000-0000-0000-000000000001"

    // MARK: Instance Properties

    /// The store which manages the biometric-protected user key in the keychain.
    let userKeyStore: UserKeyStore

    /// The store which persists SDK-encrypted ciphers.
    let cipherStore: CipherStore

    /// The store which persists SDK-encrypted folders.
    let folderStore: FolderStore

    /// The client used to make Bitwarden API and identity requests.
    var apiClient: APIClient

    /// The service which manages the app's environment URLs.
    let environmentService: EnvironmentService

    /// The service which persists the environment URLs.
    let environmentStateService: DefaultEnvironmentStateService

    /// Whether an API client was injected at initialization, in which case the environment's
    /// URLs are not applied to it.
    let isAPIClientInjected: Bool

    /// The store which persists the signed-in account's session.
    let sessionStore: SessionStore

    /// The SDK client, present only while the vault is unlocked.
    var client: Client?

    var isSignedIn: Bool {
        sessionStore.session != nil
    }

    var accountEmail: String? {
        sessionStore.session?.email
    }

    var serverHost: String {
        let urls = environmentStateService.storedEnvironmentURLs ?? .defaultUS
        let baseURL = urls.webVault ?? urls.base
        return baseURL?.host ?? "vault.bitwarden.com"
    }

    var isBiometricUnlockAvailable: Bool {
        userKeyStore.isBiometricUnlockAvailable && isSignedIn
    }

    var isBiometricUnlockEnabled: Bool {
        userKeyStore.isBiometricUnlockEnabled
    }

    // MARK: Initialization

    /// Initializes the service with the provided stores.
    ///
    /// - Parameters:
    ///   - userKeyStore: The store which manages the biometric-protected user key in the
    ///     keychain.
    ///   - cipherStore: The store which persists SDK-encrypted ciphers.
    ///   - folderStore: The store which persists SDK-encrypted folders.
    ///   - apiClient: The client used to make Bitwarden API and identity requests.
    ///   - sessionStore: The store which persists the signed-in account's session.
    ///   - environmentStateService: The service which persists the environment URLs.
    ///   - errorReporter: The service which reports non-fatal errors.
    init(
        userKeyStore: UserKeyStore = DefaultUserKeyStore(),
        cipherStore: CipherStore = DefaultCipherStore(),
        folderStore: FolderStore = DefaultFolderStore(),
        apiClient: APIClient? = nil,
        sessionStore: SessionStore = DefaultSessionStore(),
        environmentStateService: DefaultEnvironmentStateService = DefaultEnvironmentStateService(),
        errorReporter: ErrorReporter = OSLogErrorReporter(),
    ) {
        self.userKeyStore = userKeyStore
        self.cipherStore = cipherStore
        self.folderStore = folderStore
        self.sessionStore = sessionStore
        self.environmentStateService = environmentStateService
        environmentService = DefaultEnvironmentService(
            environmentStateService: environmentStateService,
            errorReporter: errorReporter,
        )
        isAPIClientInjected = apiClient != nil
        let urls = EnvironmentURLs(
            environmentURLData: environmentStateService.storedEnvironmentURLs ?? .defaultUS,
        )
        self.apiClient = apiClient ?? DefaultAPIClient(
            apiUrl: urls.apiURL,
            identityUrl: urls.identityURL,
            sessionStore: sessionStore,
        )
    }

    // MARK: Type Methods

    /// Merges the server's ciphers into the stored ciphers, replacing any stored cipher with the
    /// same identifier.
    ///
    /// - Parameters:
    ///   - server: The ciphers from the server's sync response.
    ///   - stored: The locally stored ciphers.
    /// - Returns: The merged list of ciphers.
    ///
    static func merging(
        server: [CipherDetailsResponseModel],
        into stored: [CipherDetailsResponseModel],
    ) -> [CipherDetailsResponseModel] {
        var merged = stored
        for serverCipher in server {
            guard let id = serverCipher.id else { continue }
            if let index = merged.firstIndex(where: { $0.id == id }) {
                merged[index] = serverCipher
            } else {
                merged.append(serverCipher)
            }
        }
        return merged
    }

    /// Merges the server's folders into the stored folders, replacing any stored folder with the
    /// same identifier.
    ///
    /// - Parameters:
    ///   - folders: The folders from the server's sync response.
    ///   - stored: The locally stored folders.
    /// - Returns: The merged list of folders.
    ///
    static func merging(folders: [StoredFolder], into stored: [StoredFolder]) -> [StoredFolder] {
        var merged = stored
        for serverFolder in folders {
            guard let id = serverFolder.id else { continue }
            if let index = merged.firstIndex(where: { $0.id == id }) {
                merged[index] = serverFolder
            } else {
                merged.append(serverFolder)
            }
        }
        return merged
    }

    /// The settings used to create SDK clients.
    ///
    /// - Parameters:
    ///   - apiUrl: The base URL of the Bitwarden API.
    ///   - identityUrl: The base URL of the Bitwarden identity service.
    ///
    /// - Returns: The settings for the SDK client.
    static func clientSettings(apiUrl: URL, identityUrl: URL) -> ClientSettings {
        ClientSettings(
            identityUrl: identityUrl.absoluteString,
            apiUrl: apiUrl.absoluteString,
            userAgent: "Bitwarden Mac",
            deviceType: .macOsDesktop,
            deviceIdentifier: nil,
            bitwardenClientVersion: nil,
            bitwardenPackageType: nil,
        )
    }

    /// Converts a folder identifier to the SDK's UUID-based identifier type, or `nil` when the
    /// identifier is not a UUID, such as for locally generated folders. The SDK requires only
    /// the name for folder encryption and decryption.
    static func sdkFolderId(_ id: String?) -> FolderId? {
        id.flatMap(UUID.init(uuidString:)).map(\.uuidString)
    }
}
