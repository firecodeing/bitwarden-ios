import SwiftUI

/// A row representing a vault item in the list.
struct ItemRow: View {
    /// The item displayed in the row.
    let item: VaultItem

    var body: some View {
        HStack(spacing: 12) {
            CategoryIconView(category: item.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name.isEmpty ? String(localized: "Untitled", comment: "Placeholder for a vault item with no name.") : "")
                    .font(.body.weight(item.favorite ? .semibold : .regular))
                    .lineLimit(1)
                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if item.favorite {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                    .font(.callout)
            }
        }
        .padding(.vertical, 2)
    }
}
