import Foundation

/// The item selected in the vault sidebar: either one of the fixed categories or one of the
/// user's folders.
enum SidebarSelection: Hashable {
    /// One of the fixed sidebar categories.
    case category(SidebarCategory)

    /// A folder, identified by its id.
    case folder(String)
}
