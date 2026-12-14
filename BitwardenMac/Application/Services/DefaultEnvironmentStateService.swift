import BitwardenKitMac
import Foundation

/// The macOS `EnvironmentStateService` implementation, which persists the app's environment URLs
/// in `UserDefaults`. This mirrors the iOS app's per-account URL storage in `DefaultStateService`,
/// simplified for the Mac app's single-account model.
final class DefaultEnvironmentStateService: EnvironmentStateService {
    // MARK: Properties

    /// The user defaults which persist the environment URLs.
    private let defaults: UserDefaults

    /// The key which stores the environment URLs.
    private static let environmentURLsKey = "EnvironmentURLs"

    /// The environment URLs persisted for the app's account, accessed synchronously so the API
    /// client can be built with the correct URLs on app launch.
    var storedEnvironmentURLs: EnvironmentURLData? {
        guard let data = defaults.data(forKey: Self.environmentURLsKey) else { return nil }
        return try? JSONDecoder().decode(EnvironmentURLData.self, from: data)
    }

    // MARK: Initialization

    /// Initializes the state service.
    ///
    /// - Parameter defaults: The user defaults which persist the environment URLs.
    ///
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: EnvironmentStateService

    func getEnvironmentURLs(userId: String?) async throws -> EnvironmentURLData? {
        storedEnvironmentURLs
    }

    func getPreAuthEnvironmentURLs() async -> EnvironmentURLData? {
        storedEnvironmentURLs
    }

    func setPreAuthEnvironmentURLs(_ urls: EnvironmentURLData) async {
        guard let data = try? JSONEncoder().encode(urls) else { return }
        defaults.set(data, forKey: Self.environmentURLsKey)
    }
}
