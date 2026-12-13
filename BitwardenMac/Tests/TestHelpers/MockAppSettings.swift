import Foundation

@testable import BitwardenMac

/// A mock `AppSettings` which keeps values in memory.
final class MockAppSettings: AppSettings {
    var autoLockTimeout: AutoLockTimeout = .fiveMinutes

    var isClipboardClearEnabled = false
}
