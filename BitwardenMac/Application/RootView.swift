import SwiftUI

/// The root view of the macOS app, which gates the vault behind the sign-in and unlock flows.
struct RootView: View {
    /// The store backing the app.
    @EnvironmentObject var store: VaultStore

    var body: some View {
        switch store.state {
        case .locked:
            if store.isSignedIn {
                UnlockView()
            } else {
                SignInView { _ in }
            }
        case .unlocked:
            MainView()
        }
    }
}
