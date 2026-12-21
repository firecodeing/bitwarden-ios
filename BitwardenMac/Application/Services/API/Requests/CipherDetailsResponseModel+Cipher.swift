import BitwardenSdk
import Foundation

// MARK: - CipherDetailsResponseModel + BitwardenSdk.Cipher

extension CipherDetailsResponseModel {
    // swiftlint:disable function_body_length
    /// Creates an API response model from an SDK `Cipher`, mirroring the iOS app's
    /// `CipherDetailsResponseModel.init(cipher:)` in `BitwardenSdk+Vault.swift`.
    init(cipher: BitwardenSdk.Cipher) throws {
        guard let id = cipher.id else {
            throw CipherMappingError.missingId
        }
        self.init(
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
            id: id,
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
}

/// Errors thrown when mapping between SDK and API cipher models.
enum CipherMappingError: Error {
    case missingId
}
