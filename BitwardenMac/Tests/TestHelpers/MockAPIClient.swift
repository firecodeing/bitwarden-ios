import BitwardenSdk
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

    /// The result returned by `createCipher(_:)`.
    var createCipherResult: Result<CipherDetailsResponseModel, Error> = .success(.fixture())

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

    /// The number of times `createCipher(_:)` was called.
    private(set) var createCipherCallCount = 0

    /// The SDK ciphers passed to `createCipher(_:)`.
    private(set) var createCipherCalls: [BitwardenSdk.Cipher] = []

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

    // swiftlint:disable function_body_length
    func createCipher(_ cipher: BitwardenSdk.Cipher) async throws -> CipherDetailsResponseModel {
        createCipherCallCount += 1
        createCipherCalls.append(cipher)
        if case .failure = createCipherResult {
            return try createCipherResult.get()
        }
        // Echo back the cipher as the server would, assigning an ID if the SDK cipher has none.
        // The SDK cipher from encrypt() has no id; the server assigns one.
        return CipherDetailsResponseModel(
            archivedDate: cipher.archivedDate,
            attachments: nil,
            bankAccount: nil,
            card: cipher.card.map { card in
                CipherCardModel(
                    brand: card.brand,
                    cardholderName: card.cardholderName,
                    code: card.code,
                    expMonth: card.expMonth,
                    expYear: card.expYear,
                    number: card.number,
                )
            },
            collectionIds: cipher.collectionIds,
            creationDate: cipher.creationDate,
            data: cipher.data,
            deletedDate: cipher.deletedDate,
            driversLicense: nil,
            edit: cipher.edit,
            favorite: cipher.favorite,
            fields: nil,
            folderId: cipher.folderId,
            id: cipher.id ?? UUID().uuidString.lowercased(),
            identity: cipher.identity.map { identity in
                CipherIdentityModel(
                    address1: identity.address1,
                    city: identity.city,
                    company: identity.company,
                    country: identity.country,
                    email: identity.email,
                    expirationDate: nil,
                    firstName: identity.firstName,
                    issueDate: nil,
                    issuingAuthority: nil,
                    lastName: identity.lastName,
                    licenseNumber: identity.licenseNumber,
                    middleName: identity.middleName,
                    passportNumber: identity.passportNumber,
                    phone: identity.phone,
                    postalCode: identity.postalCode,
                    ssn: identity.ssn,
                    state: identity.state,
                    title: identity.title,
                    username: identity.username,
                )
            },
            key: cipher.key,
            login: cipher.login.map { login in
                CipherLoginModel(
                    autofillOnPageLoad: login.autofillOnPageLoad,
                    password: login.password,
                    passwordRevisionDate: login.passwordRevisionDate,
                    totp: login.totp,
                    uris: login.uris?.compactMap { uri in
                        LoginURIModel(
                            match: uri.match?.rawValue,
                            uri: uri.uri,
                            uriChecksum: uri.uriChecksum,
                        )
                    },
                    username: login.username,
                )
            },
            name: cipher.name,
            notes: cipher.notes,
            organizationId: cipher.organizationId,
            organizationUseTotp: cipher.organizationUseTotp,
            passport: nil,
            passwordHistory: nil,
            permissions: nil,
            reprompt: cipher.reprompt.rawValue,
            revisionDate: cipher.revisionDate,
            secureNote: cipher.secureNote.map { note in
                CipherSecureNoteModel(type: note.type.rawValue)
            },
            sshKey: nil,
            type: cipher.type.rawValue,
            viewPassword: cipher.viewPassword,
        )
    }

    // swiftlint:enable function_body_length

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
