import BitwardenSdk
import Foundation

extension DefaultVaultService {
    // MARK: Private Methods

    /// Maps API and network errors to vault service errors.
    func performAPI<T>(_ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch let error as IdentityTokenRequestError {
            switch error {
            case .twoFactorProvidersNotConfigured, .twoFactorRequired:
                throw VaultServiceError.twoFactorRequired
            default:
                throw VaultServiceError.invalidCredentials
            }
        } catch let error as ServerError {
            throw VaultServiceError.serverError(error.message)
        } catch let error as ResponseValidationError {
            // The error response did not match a known shape; surface the status code so the
            // failure is diagnosable instead of falling through to a generic "vault locked" error.
            throw VaultServiceError.serverError(String(
                localized: "The server returned an unexpected response (HTTP \(error.response.statusCode)).",
                comment: "Message for an API response with an unrecognized error body.",
            ))
        } catch let error as DecodingError {
            throw VaultServiceError.serverError(describeDecodingError(error))
        } catch is URLError {
            throw VaultServiceError.networkUnavailable
        } catch {
            // Any other failure during an API operation — for example a response that cannot
            // be decoded — is surfaced as a server error with its underlying message instead of
            // falling through to a generic "vault is locked" alert in the UI.
            throw VaultServiceError.serverError(error.localizedDescription)
        }
    }

    /// Initializes the SDK client's user crypto with the provided decrypted user key.
    func initializeCrypto(userKey: String, email: String) async throws {
        let client = makeClient()
        try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
            userId: Self.localUserId,
            kdfParams: .pbkdf2(iterations: 600_000),
            email: email,
            accountCryptographicState: .v1(privateKey: Self.placeholderPrivateKey),
            method: .decryptedKey(decryptedUserKey: userKey),
            upgradeToken: nil,
        ))
        self.client = client
    }

    /// Initializes the SDK client's user crypto for a signed-in account by unwrapping the
    /// session's stored user key with the provided password.
    @discardableResult
    func initializeCrypto(password: String, session: Session) async throws -> Client {
        let client = makeClient()
        do {
            try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
                userId: Self.localUserId,
                kdfParams: session.sdkKdf,
                email: session.email,
                accountCryptographicState: .v1(privateKey: session.privateKey),
                method: .masterPasswordUnlock(
                    password: password,
                    masterPasswordUnlock: MasterPasswordUnlockData(
                        kdf: session.sdkKdf,
                        masterKeyWrappedUserKey: session.masterKeyWrappedUserKey,
                        salt: session.salt,
                    ),
                ),
                upgradeToken: nil,
            ))
        } catch {
            throw VaultServiceError.incorrectPassword
        }
        self.client = client
        return client
    }

    /// Creates an SDK client for the app's cryptographic operations.
    func makeClient() -> Client {
        Client(
            tokenProvider: NoOpManagedTokens(),
            settings: Self.clientSettings(
                apiUrl: environmentService.apiURL,
                identityUrl: environmentService.identityURL,
            ),
            managedSettings: ManagedSettingsBindingClient(),
        )
    }

    /// Rebuilds the API client with the environment's current URLs. The client is not rebuilt
    /// when an API client was injected at initialization.
    func rebuildAPIClient() {
        guard !isAPIClientInjected else { return }
        apiClient = DefaultAPIClient(
            apiUrl: environmentService.apiURL,
            identityUrl: environmentService.identityURL,
            sessionStore: sessionStore,
        )
    }

    /// Returns the SDK client, throwing if the vault is locked.
    func requireClient() throws -> Client {
        guard let client else { throw VaultServiceError.vaultLocked }
        return client
    }

    /// Inserts the provided cipher into the store, replacing any existing cipher with the same id.
    func upsert(_ cipher: CipherDetailsResponseModel) throws {
        var ciphers = try cipherStore.read()
        if let index = ciphers.firstIndex(where: { idsMatch($0.id, cipher.id) }) {
            ciphers[index] = cipher
        } else {
            ciphers.append(cipher)
        }
        try cipherStore.write(ciphers)
    }

    /// Applies the provided mutation to the stored cipher with the given id and persists the
    /// result.
    func update(id: String, mutate: (inout CipherDetailsResponseModel) -> Void) throws {
        var ciphers = try cipherStore.read()
        guard let index = ciphers.firstIndex(where: { idsMatch($0.id, id) }) else { return }
        mutate(&ciphers[index])
        try writeCiphers(ciphers)
    }

    /// Persists the provided ciphers.
    func writeCiphers(_ ciphers: [CipherDetailsResponseModel]) throws {
        try cipherStore.write(ciphers)
    }

    /// Compares two cipher identifiers for equality, ignoring case: the SDK normalizes UUIDs to
    /// lowercase when they cross the FFI boundary, while ids generated by the app or provided by
    /// the server may use any casing.
    func idsMatch(_ lhs: String?, _ rhs: String?) -> Bool {
        switch (lhs, rhs) {
        case let (lhs?, rhs?): lhs.caseInsensitiveCompare(rhs) == .orderedSame
        case (nil, nil): true
        default: false
        }
    }
}

/// A `ClientManagedTokens` which reports no SDK-managed access token; the app supplies tokens to
/// the server through its own API client and uses the SDK for local cryptography only.
private final class NoOpManagedTokens: ClientManagedTokens {
    func getAccessToken() async -> String? {
        nil
    }
}

/// Describes a decoding failure with the coding path and debug description so the failing field
/// of a server response can be identified.
private func describeDecodingError(_ error: DecodingError) -> String {
    let context = switch error {
    case let .dataCorrupted(ctx), let .keyNotFound(_, ctx), let .typeMismatch(_, ctx), let .valueNotFound(_, ctx):
        ctx
    default:
        DecodingError.Context(codingPath: [], debugDescription: String(describing: error))
    }
    let path = context.codingPath.map(\.stringValue).joined(separator: ".")
    let location = path.isEmpty ? "" : " at \(path)"
    return "The server response could not be decoded\(location): \(context.debugDescription)"
}
