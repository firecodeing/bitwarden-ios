import BitwardenSdk
import Foundation

extension VaultItem {
    /// Builds a `CipherView` for this item, ready to be encrypted by the SDK.
    var cipherView: CipherView {
        CipherView(
            id: id,
            organizationId: nil,
            folderId: folderId,
            collectionIds: [],
            key: nil,
            name: name,
            notes: notes,
            type: CipherType(rawValue: category.cipherTypeRawValue) ?? .login,
            login: login.map { login in
                LoginView(
                    username: login.username,
                    password: login.password,
                    passwordRevisionDate: nil,
                    uris: login.uris.map { uri in LoginUriView(uri: uri, match: nil, uriChecksum: nil) },
                    totp: login.totp,
                    autofillOnPageLoad: nil,
                    fido2Credentials: nil,
                )
            },
            identity: identity.map { identity in
                IdentityView(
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
                CardView(
                    cardholderName: card.cardholderName,
                    expMonth: card.expMonth,
                    expYear: card.expYear,
                    code: card.code,
                    brand: card.brand,
                    number: card.number,
                )
            },
            secureNote: category == .secureNote ? SecureNoteView(type: .generic) : nil,
            sshKey: nil,
            bankAccount: nil,
            driversLicense: nil,
            passport: nil,
            favorite: favorite,
            reprompt: .none,
            organizationUseTotp: false,
            edit: true,
            permissions: nil,
            viewPassword: true,
            localData: nil,
            attachments: nil,
            attachmentDecryptionFailures: nil,
            fields: nil,
            passwordHistory: nil,
            creationDate: creationDate,
            deletedDate: deletedDate,
            revisionDate: revisionDate,
            archivedDate: nil,
            partial: false,
        )
    }

    /// Creates a vault item from a decrypted `CipherView` produced by the SDK.
    init(cipherView: CipherView) {
        id = (cipherView.id ?? UUID().uuidString).lowercased()
        folderId = cipherView.folderId
        name = cipherView.name
        category = VaultItemCategory(cipherTypeRawValue: cipherView.type.rawValue) ?? .login
        notes = cipherView.notes
        login = cipherView.login.map { login in
            LoginDetails(
                username: login.username,
                password: login.password,
                totp: login.totp,
                uris: login.uris?.compactMap(\.uri) ?? [],
            )
        }
        card = cipherView.card.map { card in
            CardDetails(
                cardholderName: card.cardholderName,
                brand: card.brand,
                number: card.number,
                expMonth: card.expMonth,
                expYear: card.expYear,
                code: card.code,
            )
        }
        identity = cipherView.identity.map { identity in
            IdentityDetails(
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
        favorite = cipherView.favorite
        deletedDate = cipherView.deletedDate
        creationDate = cipherView.creationDate
        revisionDate = cipherView.revisionDate
        decryptionFailed = false
    }
}
