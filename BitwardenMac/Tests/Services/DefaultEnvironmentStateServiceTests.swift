import BitwardenKitMac
import XCTest

@testable import BitwardenMac

// MARK: - DefaultEnvironmentStateServiceTests

final class DefaultEnvironmentStateServiceTests: BitwardenMacTestCase {
    // MARK: Properties

    var defaults: UserDefaults!
    var subject: DefaultEnvironmentStateService!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        defaults = UserDefaults(suiteName: #function)
        defaults.removePersistentDomain(forName: #function)
        subject = DefaultEnvironmentStateService(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: #function)
        defaults = nil
        subject = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `getEnvironmentURLs(userId:)` returns `nil` when no URLs have been persisted.
    func test_getEnvironmentURLs_nil() async throws {
        let urls = try await subject.getEnvironmentURLs(userId: nil)
        XCTAssertNil(urls)
    }

    /// `setPreAuthEnvironmentURLs(_:)` persists the URLs for both the pre-auth and per-account
    /// accessors.
    func test_setPreAuthEnvironmentURLs() async throws {
        let urls = EnvironmentURLData(base: URL(string: "https://vault.example.com")!)
        await subject.setPreAuthEnvironmentURLs(urls)

        let stored = try await subject.getEnvironmentURLs(userId: "1")
        let preAuth = await subject.getPreAuthEnvironmentURLs()

        XCTAssertEqual(stored, urls)
        XCTAssertEqual(preAuth, urls)
    }

    /// The URLs persisted by `setPreAuthEnvironmentURLs(_:)` are readable synchronously via
    /// `storedEnvironmentURLs` and survive decoding as a `Codable` round trip.
    func test_storedEnvironmentURLs_roundTrip() async throws {
        let urls = EnvironmentURLData(
            base: URL(string: "https://vault.example.com")!,
            identity: URL(string: "https://vault.example.com/identity")!,
        )
        await subject.setPreAuthEnvironmentURLs(urls)

        XCTAssertEqual(subject.storedEnvironmentURLs, urls)
    }
}
