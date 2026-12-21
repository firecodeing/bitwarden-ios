// swiftlint:disable:this file_name
import Foundation

@testable import BitwardenMac

// MARK: - Session Fixtures

extension Session {
    /// A fixture for a signed-in session.
    static func fixture(
        email: String = "user@example.com",
        accessToken: String = "accessToken",
        refreshToken: String = "refreshToken",
        expiresAt: Date = Date(timeIntervalSince1970: 1_800_000_000),
        kdf: KdfType = .pbkdf2sha256,
        kdfIterations: Int = 600_000,
        kdfMemory: Int? = nil,
        kdfParallelism: Int? = nil,
        masterKeyWrappedUserKey: String = "2.userKey|userKey==|userKey==",
        salt: String = "user@example.com",
        privateKey: String = "2.privateKey|privateKey==|privateKey==",
    ) -> Session {
        Session(
            email: email,
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: expiresAt,
            kdf: kdf,
            kdfIterations: kdfIterations,
            kdfMemory: kdfMemory,
            kdfParallelism: kdfParallelism,
            masterKeyWrappedUserKey: masterKeyWrappedUserKey,
            salt: salt,
            privateKey: privateKey,
            lastSyncDate: nil,
            securityStamp: nil,
        )
    }
}

// MARK: - PreLoginResponseModel Fixtures

extension PreLoginResponseModel {
    /// A fixture for a pre-login response.
    static func fixture(
        kdf: KdfType = .pbkdf2sha256,
        kdfIterations: Int = 600_000,
    ) -> PreLoginResponseModel {
        PreLoginResponseModel(
            kdf: kdf,
            kdfIterations: kdfIterations,
            kdfMemory: nil,
            kdfParallelism: nil,
        )
    }
}

// MARK: - IdentityTokenResponseModel Fixtures

extension IdentityTokenResponseModel {
    /// A fixture for an identity token response.
    static func fixture(
        key: String? = "2.userKey|userKey==|userKey==",
        privateKey: String? = "2.privateKey|privateKey==|privateKey==",
        kdfIterations: Int = 600_000,
    ) -> IdentityTokenResponseModel {
        IdentityTokenResponseModel(
            forcePasswordReset: false,
            kdf: .pbkdf2sha256,
            kdfIterations: kdfIterations,
            kdfMemory: nil,
            kdfParallelism: nil,
            key: key,
            privateKey: privateKey,
            accessToken: "accessToken",
            expiresIn: 3600,
            tokenType: "Bearer",
            refreshToken: "refreshToken",
        )
    }
}

// MARK: - CipherDetailsResponseModel Fixtures

extension CipherDetailsResponseModel {
    /// A fixture for a login cipher from the sync response.
    static func fixture(
        id: String = "1",
        name: String? = "2.name|name==|name==",
        username: String? = "2.username|username==|username==",
        password: String? = "2.password|password==|password==",
        deletedDate: Date? = nil,
    ) -> CipherDetailsResponseModel {
        CipherDetailsResponseModel(
            archivedDate: nil,
            attachments: nil,
            bankAccount: nil,
            card: nil,
            collectionIds: [],
            creationDate: Date(timeIntervalSince1970: 1_700_000_000),
            data: nil,
            deletedDate: deletedDate,
            driversLicense: nil,
            edit: true,
            favorite: false,
            fields: nil,
            folderId: nil,
            id: id,
            identity: nil,
            key: nil,
            login: CipherLoginModel(
                autofillOnPageLoad: nil,
                password: password,
                passwordRevisionDate: nil,
                totp: nil,
                uris: [LoginURIModel(match: 0, uri: "2.uri|uri==|uri==", uriChecksum: nil)],
                username: username,
            ),
            name: name,
            notes: nil,
            organizationId: nil,
            organizationUseTotp: false,
            passport: nil,
            passwordHistory: nil,
            permissions: nil,
            reprompt: 0,
            revisionDate: Date(timeIntervalSince1970: 1_700_000_000),
            secureNote: nil,
            sshKey: nil,
            type: 1,
            viewPassword: true,
        )
    }
}

// MARK: - FolderResponseModel Fixtures

extension FolderResponseModel {
    /// A fixture for a folder from the sync response.
    static func fixture(
        id: String = "folder-1",
        name: String = "2.Folder|AAA=",
    ) -> FolderResponseModel {
        FolderResponseModel(
            id: id,
            name: name,
            revisionDate: Date(timeIntervalSince1970: 1_700_000_000),
        )
    }
}

// MARK: - SyncResponseModel Fixtures

extension SyncResponseModel {
    /// A fixture for a sync response.
    static func fixture(
        ciphers: [CipherDetailsResponseModel] = [],
        folders: [FolderResponseModel] = [],
    ) -> SyncResponseModel {
        SyncResponseModel(
            ciphers: ciphers,
            folders: folders,
            profile: ProfileResponseModel(
                email: "user@example.com",
                premium: false,
                securityStamp: "securityStamp",
                id: "userId",
            ),
        )
    }
}
