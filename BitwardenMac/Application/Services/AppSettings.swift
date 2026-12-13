import Foundation

/// The interval of inactivity after which the vault is locked automatically.
enum AutoLockTimeout: String, CaseIterable {
    /// Lock after one minute of inactivity.
    case oneMinute

    /// Lock after five minutes of inactivity.
    case fiveMinutes

    /// Lock after fifteen minutes of inactivity.
    case fifteenMinutes

    /// Lock after one hour of inactivity.
    case oneHour

    /// Never lock automatically.
    case never

    /// The inactivity interval in seconds, or `nil` when locking is disabled.
    var seconds: TimeInterval? {
        switch self {
        case .oneMinute: 60
        case .fiveMinutes: 5 * 60
        case .fifteenMinutes: 15 * 60
        case .oneHour: 60 * 60
        case .never: nil
        }
    }

    /// The localized name of the timeout, for display in settings.
    var localizedTitle: String {
        switch self {
        case .oneMinute:
            String(localized: "After 1 Minute", comment: "Auto-lock timeout of one minute.")
        case .fiveMinutes:
            String(localized: "After 5 Minutes", comment: "Auto-lock timeout of five minutes.")
        case .fifteenMinutes:
            String(localized: "After 15 Minutes", comment: "Auto-lock timeout of fifteen minutes.")
        case .oneHour:
            String(localized: "After 1 Hour", comment: "Auto-lock timeout of one hour.")
        case .never:
            String(localized: "Never", comment: "Auto-lock disabled.")
        }
    }
}

/// The user-configurable settings of the app.
protocol AppSettings: AnyObject {
    /// The interval of inactivity after which the vault is locked automatically.
    var autoLockTimeout: AutoLockTimeout { get set }

    /// Whether sensitive clipboard values are cleared after a delay.
    var isClipboardClearEnabled: Bool { get set }
}

/// The default `AppSettings` implementation backed by `UserDefaults`.
final class DefaultAppSettings: AppSettings {
    /// The user defaults backing the settings.
    private let defaults: UserDefaults

    /// The key which stores the auto-lock timeout.
    private static let autoLockTimeoutKey = "AutoLockTimeout"

    /// The key which stores the clipboard clear preference.
    private static let clipboardClearEnabledKey = "ClipboardClearEnabled"

    /// Initializes the settings.
    ///
    /// - Parameter defaults: The user defaults backing the settings.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var autoLockTimeout: AutoLockTimeout {
        get { AutoLockTimeout(rawValue: defaults.string(forKey: Self.autoLockTimeoutKey) ?? "") ?? .fiveMinutes }
        set { defaults.set(newValue.rawValue, forKey: Self.autoLockTimeoutKey) }
    }

    var isClipboardClearEnabled: Bool {
        get { defaults.object(forKey: Self.clipboardClearEnabledKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Self.clipboardClearEnabledKey) }
    }
}
