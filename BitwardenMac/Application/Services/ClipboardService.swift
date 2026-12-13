import AppKit
import Foundation

/// A service which copies values to the system pasteboard.
protocol ClipboardService: AnyObject {
    /// Copies the provided value to the system pasteboard.
    ///
    /// - Parameters:
    ///   - value: The value to copy.
    ///   - sensitive: Whether the value is sensitive, and should be cleared from the pasteboard
    ///     after a delay when clipboard clearing is enabled in settings.
    func copy(_ value: String, sensitive: Bool)
}

/// The default `ClipboardService` implementation backed by the system pasteboard.
final class DefaultClipboard: ClipboardService {
    /// The pasteboard to copy to.
    private let pasteboard: NSPasteboard

    /// The app settings which control clipboard clearing.
    private let settings: AppSettings

    /// The delay after which a sensitive value is cleared from the pasteboard.
    private let clearDelay: TimeInterval

    /// The work item scheduled to clear the pasteboard, if any.
    private var clearWorkItem: DispatchWorkItem?

    /// Initializes the service.
    ///
    /// - Parameters:
    ///   - pasteboard: The pasteboard to copy to, which defaults to the system pasteboard.
    ///   - settings: The app settings which control clipboard clearing.
    ///   - clearDelay: The delay after which a sensitive value is cleared, which is injectable
    ///     for testing.
    init(
        pasteboard: NSPasteboard = .general,
        settings: AppSettings,
        clearDelay: TimeInterval = 30,
    ) {
        self.pasteboard = pasteboard
        self.settings = settings
        self.clearDelay = clearDelay
    }

    deinit {
        clearWorkItem?.cancel()
    }

    func copy(_ value: String, sensitive: Bool) {
        clearWorkItem?.cancel()
        clearWorkItem = nil

        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)

        guard sensitive, settings.isClipboardClearEnabled, clearDelay > 0 else { return }
        let changeCount = pasteboard.changeCount
        let workItem = DispatchWorkItem { [weak self] in
            self?.clearIfUnchanged(from: changeCount)
        }
        clearWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + clearDelay, execute: workItem)
    }

    /// Clears the pasteboard if its contents haven't changed since the provided change count,
    /// so that values copied by the user or other apps aren't discarded.
    ///
    /// - Parameter from: The pasteboard change count observed when the value was copied.
    private func clearIfUnchanged(from changeCount: Int) {
        guard pasteboard.changeCount == changeCount else { return }
        pasteboard.clearContents()
    }

    /// Immediately runs any pending pasteboard clear. This is used by unit tests to avoid
    /// waiting for the clear delay.
    func flushPendingClear() {
        let workItem = clearWorkItem
        clearWorkItem = nil
        workItem?.perform()
    }
}
