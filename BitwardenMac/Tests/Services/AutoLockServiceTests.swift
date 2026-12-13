import XCTest

@testable import BitwardenMac

// MARK: - AutoLockServiceTests

@MainActor
class AutoLockServiceTests: BitwardenMacTestCase {
    // MARK: Properties

    var appNotificationCenter: NotificationCenter!
    var subject: AutoLockService!
    var workspaceNotificationCenter: NotificationCenter!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        appNotificationCenter = NotificationCenter()
        workspaceNotificationCenter = NotificationCenter()
        subject = AutoLockService(
            appNotificationCenter: appNotificationCenter,
            workspaceNotificationCenter: workspaceNotificationCenter,
        )
    }

    override func tearDown() {
        appNotificationCenter = nil
        subject = nil
        workspaceNotificationCenter = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `shouldLock(at:)` returns `false` before the inactivity timeout has elapsed.
    func test_shouldLock_beforeTimeout() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        subject.timeout = .fiveMinutes
        subject.recordActivity(now: now)

        XCTAssertFalse(subject.shouldLock(at: now.addingTimeInterval(4 * 60)))
    }

    /// `shouldLock(at:)` returns `true` once the inactivity timeout has elapsed.
    func test_shouldLock_afterTimeout() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        subject.timeout = .fiveMinutes
        subject.recordActivity(now: now)

        XCTAssertTrue(subject.shouldLock(at: now.addingTimeInterval(5 * 60)))
    }

    /// `shouldLock(at:)` returns `false` when the timeout is `never`.
    func test_shouldLock_never() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        subject.timeout = .never
        subject.recordActivity(now: now)

        XCTAssertFalse(subject.shouldLock(at: now.addingTimeInterval(60 * 60)))
    }

    /// `recordActivity(now:)` resets the inactivity window.
    func test_recordActivity_resetsInactivity() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        subject.timeout = .fiveMinutes
        subject.recordActivity(now: now)

        XCTAssertFalse(subject.shouldLock(at: now.addingTimeInterval(10 * 60)))

        let later = now.addingTimeInterval(10 * 60)
        subject.recordActivity(now: later)
        XCTAssertFalse(subject.shouldLock(at: later.addingTimeInterval(4 * 60)))
        XCTAssertTrue(subject.shouldLock(at: later.addingTimeInterval(5 * 60)))
    }

    /// The service doesn't trigger a lock before it has been started.
    func test_notification_beforeStart_doesNotLock() {
        var didLock = false
        subject.onLock = { didLock = true }

        workspaceNotificationCenter.post(name: NSWorkspace.willSleepNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        XCTAssertFalse(didLock)
        XCTAssertFalse(subject.isRunning)
    }

    /// A workspace sleep notification triggers a lock while the service is running.
    func test_notification_willSleep_locks() {
        subject.start()
        var didLock = false
        subject.onLock = { didLock = true }

        workspaceNotificationCenter.post(name: NSWorkspace.willSleepNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        XCTAssertTrue(didLock)
        XCTAssertFalse(subject.isRunning)
    }

    /// The screen sleeping triggers a lock while the service is running.
    func test_notification_screensDidSleep_locks() {
        subject.start()
        var didLock = false
        subject.onLock = { didLock = true }

        workspaceNotificationCenter.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        XCTAssertTrue(didLock)
    }

    /// The session resigning active triggers a lock while the service is running.
    func test_notification_sessionDidResignActive_locks() {
        subject.start()
        var didLock = false
        subject.onLock = { didLock = true }

        workspaceNotificationCenter.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        XCTAssertTrue(didLock)
    }

    /// The app terminating triggers a lock while the service is running.
    func test_notification_willTerminate_locks() {
        subject.start()
        var didLock = false
        subject.onLock = { didLock = true }

        appNotificationCenter.post(name: NSApplication.willTerminateNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        XCTAssertTrue(didLock)
    }

    /// `stop()` prevents further automatic locking until `start()` is called again.
    func test_stop_thenStart() {
        subject.start()
        subject.stop()
        XCTAssertFalse(subject.isRunning)

        subject.start()
        XCTAssertTrue(subject.isRunning)
    }
}
