import BitwardenKitMac
import BitwardenSdk
import Foundation

extension DefaultVaultService {
    // MARK: Account

    func signIn(email: String, password: String, serverURL: URL?) async throws {
        guard !password.isEmpty else { throw VaultServiceError.emptyPassword }

        if let serverURL {
            // Set the environment URLs before authenticating, mirroring the iOS app's flow of
            // saving the environment prior to login.
            await environmentService.setPreAuthURLs(urls: EnvironmentURLData(base: serverURL))
            rebuildAPIClient()
        }

        // Complete the pre-login and hash the master password for the server, mirroring the iOS
        // app's `AuthService.loginWithMasterPassword`.
        let prelogin = try await performAPI {
            try await self.apiClient.preLogin(email: email)
        }
        let authClient = makeClient()
        let passwordHash = try await authClient.auth().hashPassword(
            email: email,
            password: password,
            kdfParams: prelogin.sdkKdf,
            purpose: .serverAuthorization,
        )
        let token = try await performAPI {
            try await self.apiClient.login(email: email, passwordHash: passwordHash)
        }

        guard let userKey = token.key else {
            throw VaultServiceError.serverError(String(
                localized: "The account response did not include the vault keys.",
                comment: "Message for a login response missing the user key.",
            ))
        }
        let privateKey = token.privateKey ?? Self.placeholderPrivateKey

        // Initialize the SDK's user crypto, which derives the master key from the password and
        // unwraps the user key from the login response. An incorrect server password throws here
        // as well. This mirrors the iOS app's `AuthRepository.unlockVaultWithPassword`.
        try await initializeCrypto(
            token: token,
            email: email,
            password: password,
            userKey: userKey,
            privateKey: privateKey,
        )
        try saveSession(token: token, email: email, userKey: userKey, privateKey: privateKey)

        try await sync()
    }

    func signOut() async throws {
        guard sessionStore.session != nil else { return }
        client = nil
        try sessionStore.clear()
        try userKeyStore.removeAll()
        try cipherStore.write([])
        try folderStore.write([])
    }

    func sync() async throws {
        _ = try requireClient()
        guard var session = sessionStore.session else { throw VaultServiceError.vaultLocked }

        // Mirror the iOS app's `needsSync` check: skip the full sync when the account has not
        // been revised since the last sync. A failure of the revision check falls back to a
        // full sync rather than skipping it.
        if let lastSyncDate = session.lastSyncDate {
            let revisionDate = try? await performAPI {
                try await self.apiClient.accountRevisionDate()
            }
            if let revisionDate, lastSyncDate >= revisionDate {
                return
            }
        }

        let response = try await performAPI {
            try await self.apiClient.sync()
        }

        // Mirror the iOS app's security stamp check: a changed stamp means the account was
        // accessed from another device and the locally stored keys may no longer be valid.
        if let savedStamp = session.securityStamp,
           let currentStamp = response.profile?.securityStamp,
           savedStamp != currentStamp {
            throw VaultServiceError.serverError(String(
                localized: "Your account's security stamp changed. Please sign in again.",
                comment: "Message shown when the account security stamp changes during sync.",
            ))
        }

        // Server ciphers replace stored ciphers with the same id; local-only ciphers are kept
        // until cipher changes are pushed to the server. The iOS app replaces the whole list
        // because it pushes every edit to the server immediately; the mac app does not push
        // writes yet, so merging preserves unsynced local changes.
        let serverCiphers = response.ciphers.map(StoredCipher.init(responseModel:))
        let merged = try Self.merging(server: serverCiphers, into: cipherStore.read())
        try cipherStore.write(merged)

        // Server folders replace stored folders with the same id; local-only folders are kept
        // until folder changes are pushed to the server.
        let serverFolders = response.folders.map(StoredFolder.init(responseModel:))
        let mergedFolders = try Self.merging(folders: serverFolders, into: folderStore.read())
        try folderStore.write(mergedFolders)

        session.lastSyncDate = Date()
        if let stamp = response.profile?.securityStamp {
            session.securityStamp = stamp
        }
        try sessionStore.save(session)
    }

    // MARK: Private Methods

    /// Initializes the SDK client's user crypto from a login response, unwrapping the user key
    /// with the account's master password.
    private func initializeCrypto(
        token: IdentityTokenResponseModel,
        email: String,
        password: String,
        userKey: String,
        privateKey: String,
    ) async throws {
        let client = makeClient()
        do {
            try await client.crypto().initializeUserCrypto(req: InitUserCryptoRequest(
                userId: Self.localUserId,
                kdfParams: token.sdkKdf,
                email: email,
                accountCryptographicState: .v1(privateKey: privateKey),
                method: .masterPasswordUnlock(
                    password: password,
                    masterPasswordUnlock: MasterPasswordUnlockData(
                        kdf: token.sdkKdf,
                        masterKeyWrappedUserKey: userKey,
                        salt: email,
                    ),
                ),
                upgradeToken: nil,
            ))
        } catch {
            throw VaultServiceError.incorrectPassword
        }
        self.client = client
    }

    /// Persists the session returned by a successful login.
    private func saveSession(
        token: IdentityTokenResponseModel,
        email: String,
        userKey: String,
        privateKey: String,
    ) throws {
        try sessionStore.save(Session(
            email: email,
            accessToken: token.accessToken,
            refreshToken: token.refreshToken,
            expiresAt: Date().addingTimeInterval(TimeInterval(token.expiresIn)),
            kdf: token.kdf,
            kdfIterations: token.kdfIterations,
            kdfMemory: token.kdfMemory,
            kdfParallelism: token.kdfParallelism,
            masterKeyWrappedUserKey: userKey,
            salt: email,
            privateKey: privateKey,
            lastSyncDate: nil,
            securityStamp: nil,
        ))
    }
}
