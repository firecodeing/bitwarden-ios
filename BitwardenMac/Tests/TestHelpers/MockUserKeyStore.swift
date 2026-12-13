import Foundation

@testable import BitwardenMac

/// A mock `UserKeyStore` which keeps the vault's secrets in memory.
final class MockUserKeyStore: UserKeyStore {
    /// Whether the vault has been created.
    var hasMasterPassword = false

    /// The email address associated with the local vault.
    var email: String?

    /// The result returned by `createVault(email:password:)`.
    var createVaultResult: Result<Void, Error> = .success(())

    /// The result returned by `userKey(password:)`.
    var userKeyResult: Result<String, Error> = .success(Self.exampleUserKey)

    /// The email and password passed to `createVault(email:password:)`.
    private(set) var createVaultCalls: [(email: String, password: String)] = []

    /// The passwords passed to `userKey(password:)`.
    private(set) var userKeyPasswords: [String] = []

    /// The number of times `removeAll()` was called.
    private(set) var removeAllCallCount = 0

    /// The master password stored by `createVault(email:password:)`, used to validate unlock
    /// attempts.
    var masterPassword: String?

    /// A syntactically valid example user key: 64 bytes, base64-encoded.
    static let exampleUserKey = String(repeating: "A", count: 86) + "=="

    func createVault(email: String, password: String) throws {
        createVaultCalls.append((email, password))
        if case .failure(let error) = createVaultResult { throw error }
        hasMasterPassword = true
        self.email = email
        masterPassword = password
    }

    func userKey(password: String) throws -> String {
        userKeyPasswords.append(password)
        guard password == masterPassword else {
            throw VaultServiceError.incorrectPassword
        }
        return try userKeyResult.get()
    }

    func removeAll() throws {
        removeAllCallCount += 1
        hasMasterPassword = false
        email = nil
        masterPassword = nil
    }
}
