import AppKit
import Foundation

/// A service which locks the vault automatically after a period of user inactivity, when the
/// system sleeps or the screen locks, and when the app terminates.
@MainActor
final class AutoLockService {
    /// Called when the service decides the vault should be locked.
    var onLock: (() -> Void)?

    /// The clock used to determine the current time, which is injectable for testing.
    var now: () -> Date = Date.init

    /// The interval of inactivity after which the vault is locked.
    var timeout: AutoLockTimeout = .fiveMinutes

    /// Whether the service is currently tracking activity and able to trigger a lock.
    private(set) var isRunning = false

    /// The notification center used for app-level lifecycle notifications.
    private let appNotificationCenter: NotificationCenter

    /// The notification center used for workspace-level lifecycle notifications.
    private let workspaceNotificationCenter: NotificationCenter

    /// The time of the most recent observed user activity.
    private var lastActivity: Date

    /// The timer which periodically evaluates whether the vault should be locked.
    private var timer: Timer?

    /// The local event monitors which record user activity.
    private var eventMonitors: [Any] = []

    /// The token for the app-level notification observers.
    private var appObservers: [NSObjectProtocol] = []

    /// The token for the workspace-level notification observers.
    private var workspaceObservers: [NSObjectProtocol] = []

    /// Initializes the service.
    ///
    /// - Parameters:
    ///   - appNotificationCenter: The notification center used for app-level lifecycle
    ///     notifications, which is injectable for testing.
    ///   - workspaceNotificationCenter: The notification center used for workspace-level
    ///     lifecycle notifications, which is injectable for testing.
    init(
        appNotificationCenter: NotificationCenter = .default,
        workspaceNotificationCenter: NotificationCenter = .default,
    ) {
        self.appNotificationCenter = appNotificationCenter
        self.workspaceNotificationCenter = workspaceNotificationCenter
        lastActivity = now()
        installLifecycleObservers()
    }

    deinit {
        if let timer {
            timer.invalidate()
        }
        for monitor in eventMonitors {
            NSEvent.removeMonitor(monitor)
        }
        for observer in appObservers {
            appNotificationCenter.removeObserver(observer)
        }
        for observer in workspaceObservers {
            workspaceNotificationCenter.removeObserver(observer)
        }
    }

    /// Starts tracking user activity and automatically locking the vault.
    func start() {
        recordActivity()
        isRunning = true
        installEventMonitors()
        scheduleTimer()
    }

    /// Stops tracking user activity and automatically locking the vault.
    func stop() {
        isRunning = false
        timer?.invalidate()
        timer = nil
        for monitor in eventMonitors {
            NSEvent.removeMonitor(monitor)
        }
        eventMonitors = []
    }

    /// Records user activity, resetting the inactivity timer.
    func recordActivity(now: Date? = nil) {
        lastActivity = now ?? self.now()
    }

    /// Whether the vault should be locked at the provided time.
    ///
    /// - Parameter at: The time at which to evaluate the inactivity timeout, which defaults to
    ///   the current time.
    /// - Returns: Whether the inactivity timeout has elapsed.
    func shouldLock(at date: Date? = nil) -> Bool {
        guard let seconds = timeout.seconds else { return false }
        let current = date ?? now()
        return current.timeIntervalSince(lastActivity) >= seconds
    }

    /// Installs the app and workspace lifecycle observers, which trigger a lock on system sleep,
    /// screen lock, and app termination.
    private func installLifecycleObservers() {
        let lockHandler: (Notification) -> Void = { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning else { return }
                self.stop()
                self.onLock?()
            }
        }
        appObservers = [
            appNotificationCenter.addObserver(
                forName: NSApplication.willTerminateNotification,
                object: nil,
                queue: .main,
                using: lockHandler,
            ),
        ]
        workspaceObservers = [
            workspaceNotificationCenter.addObserver(
                forName: NSWorkspace.willSleepNotification,
                object: nil,
                queue: .main,
                using: lockHandler,
            ),
            workspaceNotificationCenter.addObserver(
                forName: NSWorkspace.screensDidSleepNotification,
                object: nil,
                queue: .main,
                using: lockHandler,
            ),
            workspaceNotificationCenter.addObserver(
                forName: NSWorkspace.sessionDidResignActiveNotification,
                object: nil,
                queue: .main,
                using: lockHandler,
            ),
        ]
    }

    /// Installs the local event monitors which record user activity.
    private func installEventMonitors() {
        guard eventMonitors.isEmpty else { return }
        let mask: NSEvent.EventTypeMask = [
            .keyDown,
            .leftMouseDown,
            .rightMouseDown,
            .otherMouseDown,
            .scrollWheel,
        ]
        eventMonitors = [
            NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
                self?.recordActivity()
                return event
            },
        ].compactMap(\.self)
    }

    /// Schedules the timer which periodically evaluates whether the vault should be locked.
    private func scheduleTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning, self.shouldLock() else { return }
                self.stop()
                self.onLock?()
            }
        }
    }
}
