import XCTest

@testable import BitwardenMac

// MARK: - VaultItemTests

class VaultItemTests: BitwardenMacTestCase {
    // MARK: Tests

    /// `init(category:)` creates an empty item of the provided category with a fresh identifier.
    func test_init_withCategory() {
        let item = VaultItem(category: .login)
        XCTAssertFalse(item.id.isEmpty)
        XCTAssertEqual(item.name, "")
        XCTAssertEqual(item.category, .login)
        XCTAssertNotNil(item.login)
        XCTAssertNil(item.card)
        XCTAssertNil(item.identity)
        XCTAssertNil(item.notes)
        XCTAssertFalse(item.favorite)
        XCTAssertNil(item.deletedDate)
    }

    /// `init(category:)` for a card creates empty card details.
    func test_init_cardCategory() {
        let item = VaultItem(category: .card)
        XCTAssertNotNil(item.card)
        XCTAssertNil(item.login)
        XCTAssertNil(item.identity)
    }

    /// `init(category:)` for an identity creates empty identity details.
    func test_init_identityCategory() {
        let item = VaultItem(category: .identity)
        XCTAssertNotNil(item.identity)
        XCTAssertNil(item.login)
        XCTAssertNil(item.card)
    }

    /// `subtitle` returns the username for a login.
    func test_subtitle_login() {
        var item = VaultItem.fixture(category: .login)
        item.login?.username = "user@example.com"
        XCTAssertEqual(item.subtitle, "user@example.com")
    }

    /// `subtitle` returns the brand for a card.
    func test_subtitle_card() {
        var item = VaultItem.fixture(category: .card)
        item.card?.brand = "Visa"
        XCTAssertEqual(item.subtitle, "Visa")
    }

    /// `subtitle` returns the full name for an identity.
    func test_subtitle_identity() {
        var item = VaultItem.fixture(category: .identity)
        item.identity?.firstName = "First"
        item.identity?.lastName = "Last"
        XCTAssertEqual(item.subtitle, "First Last")
    }

    /// `subtitle` returns the notes for a secure note.
    func test_subtitle_secureNote() {
        let item = VaultItem.fixture(category: .secureNote)
        XCTAssertEqual(item.subtitle, "Example note.")
    }
}
