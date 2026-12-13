import SwiftUI

import SwiftUI

/// The root view of the macOS app, which gates the vault behind the unlock flow.
struct RootView: View {
    /// The store backing the app.
    @EnvironmentObject var store: VaultStore

    var body: some View {
        switch store.state {
        case .settingUp:
            UnlockView(mode: .setUp)
        case .locked:
            UnlockView(mode: .unlock)
        case .unlocked:
            MainView()
        }
    }
}
