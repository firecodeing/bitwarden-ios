import XCTest

@testable import BitwardenMac

// MARK: - DefaultClipboardTests

@MainActor
class DefaultClipboardTests: BitwardenMacTestCase {
    // MARK: Properties

    var pasteboard: NSPasteboard!
    var settings: MockAppSettings!
    var subject: DefaultClipboard!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        pasteboard = NSPasteboard(name: NSPasteboard.Name("bitwarden-mac-tests-\(UUID().uuidString)"))
        settings = MockAppSettings()
        subject = DefaultClipboard(pasteboard: pasteboard, settings: settings, clearDelay: 30)
    }

    override func tearDown() {
        pasteboard.releaseGlobally()
        pasteboard = nil
        settings = nil
        subject = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `copy(_:sensitive:)` places the value on the pasteboard.
    func test_copy() {
        subject.copy("example", sensitive: false)

        XCTAssertEqual(pasteboard.string(forType: .string), "example")
    }

    /// A sensitive value isn't cleared when clipboard clearing is disabled.
    func test_copy_sensitive_clearDisabled() {
        settings.isClipboardClearEnabled = false

        subject.copy("secret", sensitive: true)
        subject.flushPendingClear()

        XCTAssertEqual(pasteboard.string(forType: .string), "secret")
    }

    /// A sensitive value is cleared after the delay when clipboard clearing is enabled.
    func test_copy_sensitive_clearsAfterDelay() {
        settings.isClipboardClearEnabled = true

        subject.copy("secret", sensitive: true)
        XCTAssertEqual(pasteboard.string(forType: .string), "secret")

        subject.flushPendingClear()
        XCTAssertNil(pasteboard.string(forType: .string))
    }

    /// A non-sensitive value isn't cleared even when clipboard clearing is enabled.
    func test_copy_nonSensitive_notCleared() {
        settings.isClipboardClearEnabled = true

        subject.copy("example", sensitive: false)
        subject.flushPendingClear()

        XCTAssertEqual(pasteboard.string(forType: .string), "example")
    }

    /// Clearing doesn't discard values copied after the sensitive value.
    func test_copy_sensitive_doesNotClearNewerContent() {
        settings.isClipboardClearEnabled = true

        subject.copy("secret", sensitive: true)
        pasteboard.clearContents()
        pasteboard.setString("user content", forType: .string)

        subject.flushPendingClear()

        XCTAssertEqual(pasteboard.string(forType: .string), "user content")
    }
}
