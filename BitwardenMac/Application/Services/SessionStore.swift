import BitwardenSdk
import Foundation
import Security

// MARK: - Session

/// The authenticated session of a Bitwarden account, persisted in the keychain.
///
/// This mirrors the account tokens and cryptographic state that the iOS app stores via its
/// `StateService` and `KeychainRepository`.
struct Session: Codable, Equatable, KdfConfigProtocol {
    /// The email address of the account.
    var email: String

    /// The access token used to authenticate API requests.
    var accessToken: String

    /// The token used to refresh the access token when it expires.
    var refreshToken: String

    /// The date at which the access token expires.
    var expiresAt: Date

    // MARK: KDF Configuration

    /// The type of KDF algorithm to use.
    var kdf: KdfType

    /// The number of iterations to use when calculating a password hash.
    var kdfIterations: Int

    /// The amount of memory to use when calculating a password hash.
    var kdfMemory: Int?

    /// The number of threads to use when calculating a password hash.
    var kdfParallelism: Int?

    // MARK: Cryptographic State

    /// The user's symmetric key, encrypted with the master key. The SDK derives the master key
    /// from the account's password and unwraps the user key to initialize its user crypto.
    var masterKeyWrappedUserKey: String

    /// The cryptographic salt used to derive the master key, typically the account's email
    /// address.
    var salt: String

    /// The user's encrypted private key, used as the account's V1 cryptographic state when
    /// initializing the SDK's user crypto.
    var privateKey: String

    /// The date of the last successful vault sync, used to skip unnecessary full syncs,
    /// mirroring the iOS app's last sync time tracking.
    var lastSyncDate: Date?

    /// The account's security stamp at the last sync, used to detect changes made from other
    /// devices, mirroring the iOS app's security stamp check.
    var securityStamp: String?
}

// MARK: - SessionStore

/// A store which persists the authenticated session of a Bitwarden account in the keychain.
protocol SessionStore: AnyObject {
    /// The current session, if the user is signed in.
    var session: Session? { get }

    /// Replaces the current session with the provided session.
    func save(_ session: Session) throws

    /// Removes the current session.
    func clear() throws
}

// MARK: - DefaultSessionStore

/// The default `SessionStore` implementation backed by the keychain.
final class DefaultSessionStore: SessionStore {
    /// The default keychain service identifier used for the session item.
    private static let defaultService = "com.bitwarden.mac.session"

    /// The keychain account identifier for the session item.
    private static let sessionAccount = "session"

    /// The keychain service identifier used for the session item.
    let service: String

    var session: Session? {
        guard let data = try? readData() else { return nil }
        return try? JSONDecoder.defaultDecoder.decode(Session.self, from: data)
    }

    /// Initializes the store.
    ///
    /// - Parameter service: The keychain service identifier used for the session item, which
    ///   defaults to the production identifier.
    init(service: String = DefaultSessionStore.defaultService) {
        self.service = service
    }

    func save(_ session: Session) throws {
        try writeData(JSONEncoder.defaultEncoder.encode(session))
    }

    func clear() throws {
        try deleteItem()
    }

    // MARK: Private Methods

    /// Reads the session data from the keychain.
    private func readData() throws -> Data? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status != errSecItemNotFound else { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw VaultServiceError.keychainUnavailable
        }
        return data
    }

    /// Writes the session data to the keychain, replacing any existing item.
    private func writeData(_ data: Data) throws {
        try deleteItem()
        var query = baseQuery()
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultServiceError.keychainUnavailable
        }
    }

    /// Deletes the keychain item, ignoring missing items.
    private func deleteItem() throws {
        let status = SecItemDelete(baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw VaultServiceError.keychainUnavailable
        }
    }

    /// The base keychain query for the session item.
    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: Self.sessionAccount,
        ]
    }
}
