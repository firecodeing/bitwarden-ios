import SwiftUI

/// A placeholder view shown when a column of the vault has no content to display.
struct EmptyStateView: View {
    /// The localized title of the empty state.
    let title: String

    /// The symbol displayed above the title.
    let systemImage: String

    /// The localized message describing the empty state, if any.
    var message: String?

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
