import BitwardenSdk
import Foundation

// MARK: - StoredFolder + FolderResponseModel

extension StoredFolder {
    /// Creates a snapshot of a folder from the API's sync response model.
    ///
    /// - Parameter responseModel: The API response model for the folder.
    init(responseModel: FolderResponseModel) {
        id = responseModel.id
        name = responseModel.name
        revisionDate = responseModel.revisionDate
    }
}

// MARK: - StoredCipher
extension StoredCipher {
    /// Creates a snapshot of an SDK-encrypted `Cipher`.
    init(cipher: Cipher) {
        id = cipher.id
        folderId = cipher.folderId
        key = cipher.key
        name = cipher.name
        notes = cipher.notes
        type = cipher.type.rawValue
        login = cipher.login.map { login in
            StoredLogin(
                username: login.username,
                password: login.password,
                totp: login.totp,
                uris: login.uris?.compactMap(\.uri) ?? [],
            )
        }
        card = cipher.card.map { card in
            StoredCard(
                cardholderName: card.cardholderName,
                brand: card.brand,
                number: card.number,
                expMonth: card.expMonth,
                expYear: card.expYear,
                code: card.code,
            )
        }
        identity = cipher.identity.map { identity in
            StoredIdentity(
                title: identity.title,
                firstName: identity.firstName,
                middleName: identity.middleName,
                lastName: identity.lastName,
                company: identity.company,
                email: identity.email,
                phone: identity.phone,
                address1: identity.address1,
                city: identity.city,
                state: identity.state,
                postalCode: identity.postalCode,
                country: identity.country,
                ssn: identity.ssn,
                username: identity.username,
                passportNumber: identity.passportNumber,
                licenseNumber: identity.licenseNumber,
            )
        }
        secureNoteType = cipher.secureNote?.type.rawValue
        favorite = cipher.favorite
        reprompt = cipher.reprompt.rawValue
        creationDate = cipher.creationDate
        deletedDate = cipher.deletedDate
        revisionDate = cipher.revisionDate
    }

    /// Creates a snapshot of a cipher from the API's sync response model, mirroring the iOS
    /// app's `Cipher(responseModel:)` mapping.
    ///
    /// - Parameter responseModel: The API response model for the cipher.
    init(responseModel: CipherDetailsResponseModel) {
        id = responseModel.id
        folderId = responseModel.folderId
        key = responseModel.key
        name = responseModel.name
        notes = responseModel.notes
        type = responseModel.type
        login = responseModel.login.map { login in
            StoredLogin(
                username: login.username,
                password: login.password,
                totp: login.totp,
                uris: login.uris?.compactMap(\.uri) ?? [],
            )
        }
        card = responseModel.card.map { card in
            StoredCard(
                cardholderName: card.cardholderName,
                brand: card.brand,
                number: card.number,
                expMonth: card.expMonth,
                expYear: card.expYear,
                code: card.code,
            )
        }
        identity = responseModel.identity.map { identity in
            StoredIdentity(
                title: identity.title,
                firstName: identity.firstName,
                middleName: identity.middleName,
                lastName: identity.lastName,
                company: identity.company,
                email: identity.email,
                phone: identity.phone,
                address1: identity.address1,
                city: identity.city,
                state: identity.state,
                postalCode: identity.postalCode,
                country: identity.country,
                ssn: identity.ssn,
                username: identity.username,
                passportNumber: identity.passportNumber,
                licenseNumber: identity.licenseNumber,
            )
        }
        secureNoteType = responseModel.secureNote?.type
        favorite = responseModel.favorite
        reprompt = responseModel.reprompt ?? 0
        creationDate = responseModel.creationDate
        deletedDate = responseModel.deletedDate
        revisionDate = responseModel.revisionDate
    }

    /// Rebuilds the SDK `Cipher` from this snapshot so the SDK can decrypt it.
    var cipher: Cipher {
        Cipher(
            id: id,
            organizationId: nil,
            folderId: folderId,
            collectionIds: [],
            key: key,
            name: name ?? "",
            notes: notes,
            type: CipherType(rawValue: type) ?? .login,
            login: login.map { login in
                Login(
                    username: login.username,
                    password: login.password,
                    passwordRevisionDate: nil,
                    uris: login.uris.map { uri in LoginUri(uri: uri, match: nil, uriChecksum: nil) },
                    totp: login.totp,
                    autofillOnPageLoad: nil,
                    fido2Credentials: nil,
                )
            },
            identity: identity.map { identity in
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
            card: card.map { card in
                Card(
                    cardholderName: card.cardholderName,
                    expMonth: card.expMonth,
                    expYear: card.expYear,
                    code: card.code,
                    brand: card.brand,
                    number: card.number,
                )
            },
            secureNote: secureNoteType.flatMap { SecureNoteType(rawValue: $0) }.map { SecureNote(type: $0) },
            sshKey: nil,
            bankAccount: nil,
            driversLicense: nil,
            passport: nil,
            favorite: favorite,
            reprompt: CipherRepromptType(rawValue: reprompt) ?? .none,
            organizationUseTotp: false,
            edit: true,
            permissions: nil,
            viewPassword: true,
            localData: nil,
            attachments: nil,
            fields: nil,
            passwordHistory: nil,
            creationDate: creationDate,
            deletedDate: deletedDate,
            revisionDate: revisionDate,
            archivedDate: nil,
            data: nil,
            partialData: nil,
        )
    }
}
