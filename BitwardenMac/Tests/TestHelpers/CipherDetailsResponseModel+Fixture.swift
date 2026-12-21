import Foundation

@testable import BitwardenMac

extension CipherDetailsResponseModel {
    /// A fixture with the provided encrypted name and type raw value.
    static func fixture(
        id: String? = "00000000-0000-0000-0000-000000000001",
        name: String = "2.Name|AAA=",
        type: UInt8 = 1,
    ) -> CipherDetailsResponseModel {
        CipherDetailsResponseModel(
            archivedDate: nil,
            attachments: nil,
            bankAccount: nil,
            card: nil,
            collectionIds: nil,
            creationDate: Date(timeIntervalSince1970: 1_700_000_000),
            data: nil,
            deletedDate: nil,
            driversLicense: nil,
            edit: true,
            favorite: false,
            fields: nil,
            folderId: nil,
            id: id,
            identity: nil,
            key: "2.Key|AAA=",
            login: type == 1
                ? CipherLoginModel(
                    autofillOnPageLoad: nil,
                    password: "2.Password|AAA=",
                    passwordRevisionDate: nil,
                    totp: nil,
                    uris: [LoginURIModel(match: nil, uri: "2.Uri|AAA=", uriChecksum: nil)],
                    username: "2.Username|AAA=",
                )
                : nil,
            name: name,
            notes: nil,
            organizationId: nil,
            organizationUseTotp: false,
            passport: nil,
            passwordHistory: nil,
            permissions: nil,
            reprompt: 0,
            revisionDate: Date(timeIntervalSince1970: 1_700_000_100),
            secureNote: type == 2 ? CipherSecureNoteModel(type: 0) : nil,
            sshKey: nil,
            type: type,
            viewPassword: true,
        )
    }
}
