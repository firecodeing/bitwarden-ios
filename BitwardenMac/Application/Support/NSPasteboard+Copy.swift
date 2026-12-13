import AppKit

extension NSPasteboard {
    /// Copies the provided string to the general pasteboard, ignoring `nil` and empty values.
    ///
    /// - Parameter value: The string to copy, if any.
    func copyText(_ value: String?) {
        guard let value, !value.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
    }
}
