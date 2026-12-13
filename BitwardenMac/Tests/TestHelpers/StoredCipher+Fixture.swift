import Foundation

@testable import BitwardenMac

extension StoredCipher {
    /// A fixture with the provided encrypted name and type raw value.
    static func fixture(
        name: String = "2.Name|AAA=",
        type: UInt8 = 1,
    ) -> StoredCipher {
        StoredCipher(
            id: "00000000-0000-0000-0000-000000000001",
            folderId: nil,
            key: "2.Key|AAA=",
            name: name,
            notes: nil,
            type: type,
            login: type == 1
                ? StoredLogin(
                    username: "2.Username|AAA=",
                    password: "2.Password|AAA=",
                    totp: nil,
                    uris: ["2.Uri|AAA="],
                )
                : nil,
            card: nil,
            identity: nil,
            secureNoteType: type == 2 ? 0 : nil,
            favorite: false,
            reprompt: 0,
            creationDate: Date(timeIntervalSince1970: 1_700_000_000),
            deletedDate: nil,
            revisionDate: Date(timeIntervalSince1970: 1_700_000_100),
        )
    }
}
