import SwiftUI

/// The strength of a password, as shown next to the password in the item detail view.
enum PasswordStrength {
    /// The password is easily guessable.
    case weak

    /// The password provides some resistance to guessing.
    case fair

    /// The password is resistant to guessing.
    case strong

    /// The password is highly resistant to guessing.
    case fantastic

    /// Evaluates the strength of the provided password based on its length and character
    /// variety.
    ///
    /// - Parameter password: The password to evaluate, if any.
    init(password: String?) {
        guard let password, !password.isEmpty else {
            self = .weak
            return
        }
        var characterClasses = 0
        if password.contains(where: \.isLowercase) { characterClasses += 1 }
        if password.contains(where: \.isUppercase) { characterClasses += 1 }
        if password.contains(where: \.isNumber) { characterClasses += 1 }
        if password.contains(where: { !$0.isLetter && !$0.isNumber }) { characterClasses += 1 }
        let length = password.count
        switch (length, characterClasses) {
        case (..<8, _):
            self = .weak
        case (..<12, 1):
            self = .weak
        case (..<12, _):
            self = .fair
        case (..<16, ...2):
            self = .fair
        case (..<20, _):
            self = .strong
        default:
            self = .fantastic
        }
    }

    /// The localized name of the strength level.
    var localizedTitle: String {
        switch self {
        case .weak:
            String(localized: "Weak", comment: "Label for a weak password.")
        case .fair:
            String(localized: "Fair", comment: "Label for a fair password.")
        case .strong:
            String(localized: "Strong", comment: "Label for a strong password.")
        case .fantastic:
            String(localized: "Fantastic", comment: "Label for a fantastic password.")
        }
    }

    /// The color representing the strength level.
    var color: Color {
        switch self {
        case .weak: .red
        case .fair: .orange
        case .strong: .green
        case .fantastic: .green
        }
    }

    /// The icon representing the strength level.
    var systemImage: String {
        switch self {
        case .weak: "xmark.circle.fill"
        case .fair: "exclamationmark.circle.fill"
        case .strong: "checkmark.circle.fill"
        case .fantastic: "checkmark.seal.fill"
        }
    }
}
