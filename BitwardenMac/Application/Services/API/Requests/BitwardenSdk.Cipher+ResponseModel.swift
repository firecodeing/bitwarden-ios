import BitwardenSdk
import Foundation

// MARK: - BitwardenSdk.Cipher + CipherDetailsResponseModel

extension BitwardenSdk.Cipher {
    // swiftlint:disable function_body_length
    /// Creates an SDK `Cipher` from the API's sync response model, mirroring the iOS app's
    /// `Cipher.init(responseModel:)` in `BitwardenSdk+Vault.swift`.
    init?(responseModel model: CipherDetailsResponseModel) {
        guard let id = model.id else { return nil }
        self.init(
            id: id,
            organizationId: model.organizationId,
            folderId: model.folderId,
            collectionIds: model.collectionIds ?? [],
            key: model.key,
            name: model.name,
            notes: model.notes,
            type: CipherType(rawValue: model.type) ?? .login,
            login: model.login.map { login in
                Login(
                    username: login.username,
                    password: login.password,
                    passwordRevisionDate: login.passwordRevisionDate,
                    uris: login.uris?.compactMap { uri in
                        LoginUri(
                            uri: uri.uri,
                            match: uri.match.flatMap { UInt8(exactly: $0) }.flatMap(UriMatchType.init(rawValue:)),
                            uriChecksum: uri.uriChecksum,
                        )
                    },
                    totp: login.totp,
                    autofillOnPageLoad: login.autofillOnPageLoad,
                    fido2Credentials: nil,
                )
            },
            identity: model.identity.map { identity in
                Identity(
                    title: identity.title,
                    firstName: identity.firstName,
                    middleName: identity.middleName,
                    lastName: identity.lastName,
                    address1: identity.address1,
                    address2: nil,
                    address3: nil,
                    city: identity.city,
                    state: identity.state,
                    postalCode: identity.postalCode,
                    country: identity.country,
                    company: identity.company,
                    email: identity.email,
                    phone: identity.phone,
                    ssn: identity.ssn,
                    username: identity.username,
                    passportNumber: identity.passportNumber,
                    licenseNumber: identity.licenseNumber,
                )
            },
            card: model.card.map { card in
                Card(
                    cardholderName: card.cardholderName,
                    expMonth: card.expMonth,
                    expYear: card.expYear,
                    code: card.code,
                    brand: card.brand,
                    number: card.number,
                )
            },
            secureNote: model.secureNote.flatMap { note in
                note.type.flatMap { SecureNoteType(rawValue: $0) }.map { SecureNote(type: $0) }
            },
            sshKey: nil,
            bankAccount: nil,
            driversLicense: nil,
            passport: nil,
            favorite: model.favorite,
            reprompt: CipherRepromptType(rawValue: model.reprompt ?? 0) ?? .none,
            organizationUseTotp: model.organizationUseTotp,
            edit: model.edit,
            permissions: nil,
            viewPassword: model.viewPassword,
            localData: nil,
            attachments: nil,
            fields: nil,
            passwordHistory: nil,
            creationDate: model.creationDate,
            deletedDate: model.deletedDate,
            revisionDate: model.revisionDate,
            archivedDate: model.archivedDate,
            data: model.data,
            partialData: nil,
        )
    }
    // swiftlint:enable function_body_length
}
