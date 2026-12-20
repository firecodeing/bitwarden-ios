import SwiftUI

/// The detail view of the selected vault item.
struct ItemDetailView: View {
    // MARK: Instance Properties

    /// The store backing the view.
    @ObservedObject var store: VaultStore

    /// The item to display.
    let item: VaultItem

    /// Whether the passwords and card numbers are revealed in the view.
    @State var isSensitiveVisible = false

    var body: some View {
        if item.decryptionFailed {
            decryptionFailedView
                .navigationTitle(item.name)
        } else {
            defaultContent
        }
    }

    /// The detail view for an item that could not be decrypted, mirroring the iOS app's
    /// placeholder items: no decrypted content is shown, and no actions that could modify the
    /// stored cipher are offered.
    private var decryptionFailedView: some View {
        VStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title)
                .foregroundStyle(.secondary)
            Text(
                String(
                    localized: "This item cannot be decrypted.",
                    comment: "Message shown when a vault item cannot be decrypted with the current user key.",
                ),
            )
            .multilineTextAlignment(.center)
            Text(
                String(
                    localized: "It may belong to an organization or was encrypted with a different key.",
                    comment: "Explanation of why a vault item cannot be decrypted.",
                ),
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The detail view of an item with decrypted content.
    @ViewBuilder private var defaultContent: some View {
        VStack(spacing: 0) {
            header
            if let strength = passwordWarning {
                warningBanner(strength)
            }
            Form {
                itemFields
                if let notes = item.notes, !notes.isEmpty {
                    Section(String(localized: "Notes", comment: "Header for the notes section of a vault item.")) {
                        Text(notes)
                            .textSelection(.enabled)
                    }
                }
                Section(
                    String(
                        localized: "Item Details",
                        comment: "Header for the metadata section of a vault item.",
                    ),
                ) {
                    LabeledContent(String(localized: "Created", comment: "Label for a vault item's creation date.")) {
                        Text(item.creationDate, style: .date)
                    }
                    LabeledContent(String(localized: "Updated", comment: "Label for a vault item's revision date.")) {
                        Text(item.revisionDate, style: .date)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle(item.name)
        .toolbar {
            ToolbarItemGroup {
                if item.category == .login {
                    Button {
                        store.copyValue(item.login?.username)
                    } label: {
                        Image(systemName: "person.crop.rectangle")
                    }
                    .keyboardShortcut("u", modifiers: [.command, .shift])
                    .help(Text(String(localized: "Copy Username", comment: "Button to copy a login's username.")))

                    Button {
                        store.copyValue(item.login?.password, sensitive: true)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                    .help(Text(String(localized: "Copy Password", comment: "Button to copy a login's password.")))
                }
                if item.deletedDate == nil {
                    Button {
                        store.editingItem = item
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .help(Text(String(localized: "Edit Item", comment: "Button to edit a vault item.")))

                    Button(role: .destructive) {
                        Task { await store.trash(item) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .help(Text(String(
                        localized: "Move to Trash",
                        comment: "Button to move a vault item to the trash.",
                    )))
                } else {
                    Button {
                        Task { await store.restore(item) }
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .help(Text(String(localized: "Restore", comment: "Button to restore a vault item from the trash.")))

                    Button(role: .destructive) {
                        Task { await store.deletePermanently(item) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .help(Text(String(
                        localized: "Delete Permanently",
                        comment: "Button to permanently delete a vault item.",
                    )))
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if hasSensitiveFields {
                Toggle(isOn: $isSensitiveVisible) {
                    Label(
                        String(
                            localized: "Show Hidden Fields",
                            comment: "Toggle to reveal hidden fields in a vault item.",
                        ),
                        systemImage: isSensitiveVisible ? "eye.slash" : "eye",
                    )
                }
                .padding(8)
            }
        }
        .onAppear {
            isSensitiveVisible = false
        }
    }

    /// The strength of the item's password when it is weak enough to warn about, if any.
    private var passwordWarning: PasswordStrength? {
        guard item.category == .login, let password = item.login?.password, !password.isEmpty else {
            return nil
        }
        let strength = PasswordStrength(password: password)
        return strength == .weak || strength == .fair ? strength : nil
    }

    /// The header showing the item's icon, name, and subtitle.
    private var header: some View {
        HStack(spacing: 14) {
            CategoryIconView(category: item.category, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            favoriteButton
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    /// A button toggling the item's favorite status.
    private var favoriteButton: some View {
        Button {
            var updated = item
            updated.favorite.toggle()
            Task { await store.save(updated) }
        } label: {
            Image(systemName: item.favorite ? "star.fill" : "star")
                .foregroundStyle(item.favorite ? Color.yellow : Color.secondary)
                .font(.title3)
        }
        .buttonStyle(.plain)
        .help(Text(item.favorite
                ? String(localized: "Remove Favorite", comment: "Button to remove an item from favorites.")
                : String(localized: "Add Favorite", comment: "Button to add an item to favorites.")))
    }

    // MARK: Methods

    /// A banner warning about the strength of the item's password.
    ///
    /// - Parameter strength: The strength that triggered the warning.
    private func warningBanner(_ strength: PasswordStrength) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(strength.color)
            VStack(alignment: .leading, spacing: 1) {
                Text(String(localized: "Weak Password", comment: "Title of the weak password warning banner."))
                    .font(.callout.weight(.semibold))
                Text(String(
                    localized: "Consider updating this password to keep the account safe.",
                    comment: "Message of the weak password warning banner.",
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(strength.color.opacity(0.1))
    }
}

/// A non-empty display field of an identity in the detail view.
struct IdentityDisplayField {
    /// The localized label of the field.
    let label: String

    /// The value of the field.
    let value: String

    /// Whether the field is sensitive and hidden until revealed.
    let sensitive: Bool
}
