import SwiftUI

/// A rounded, colorful icon tile for a vault item category, matching the tiles used throughout
/// the vault lists and detail views. The tile colors adapt to light and dark mode through the
/// asset catalog.
struct CategoryIconView: View {
    /// The category to display an icon for.
    let category: VaultItemCategory

    /// The side length of the tile.
    var size: CGFloat = 28

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: category.systemImage)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(.white)
            }
    }

    /// The adaptive color representing the category.
    private var color: Color {
        switch category {
        case .login: Color("categoryLogin")
        case .secureNote: Color("categorySecureNote")
        case .card: Color("categoryCard")
        case .identity: Color("categoryIdentity")
        }
    }
}
