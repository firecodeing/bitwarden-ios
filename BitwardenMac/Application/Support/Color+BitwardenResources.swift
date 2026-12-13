import BitwardenResourcesMac
import SwiftUI

extension Color {
    /// Creates a color from the shared adaptive color assets in `BitwardenResources`, which
    /// provide light and dark mode variants.
    ///
    /// - Parameter name: The name of the color asset.
    init(bwResource name: String) {
        self.init(name, bundle: Bundle(for: Resources.self))
    }
}
