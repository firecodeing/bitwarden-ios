import AppKit

extension NSWindow {
    /// Makes the search field in this window's view hierarchy the first responder, if present.
    func focusSearchField() {
        guard let searchField = Self.findSearchField(in: contentView) else { return }
        makeFirstResponder(searchField)
    }

    /// Finds the first `NSSearchField` in the provided view hierarchy.
    ///
    /// - Parameter view: The view whose subviews to search.
    /// - Returns: The first search field found, if any.
    private static func findSearchField(in view: NSView?) -> NSSearchField? {
        guard let view else { return nil }
        if let searchField = view as? NSSearchField {
            return searchField
        }
        for subview in view.subviews {
            if let searchField = findSearchField(in: subview) {
                return searchField
            }
        }
        return nil
    }
}
