import SwiftUI

/// The view displaying the vault contents after the vault has been unlocked.
struct VaultView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "archivebox")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(String(localized: "No vault items", comment: "Title of the empty state for the vault."))
                .font(.headline)
            Text(String(
                localized: "Sign in to an account to sync your vault items.",
                comment: "Instructions shown in the vault empty state.",
            ))
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
