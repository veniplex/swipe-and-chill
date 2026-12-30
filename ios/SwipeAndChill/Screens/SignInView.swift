import SwiftUI

/// Google or GitHub, as in the browser. Signing in for the first time creates the account.
struct SignInView: View {
    @Environment(Account.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 260

    var body: some View {
        NavigationStack {
            ScrollView {
                SignInButtons()
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 + 80 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
            }
        }
        .presentationDetents([.height(height), .large])
        .onChange(of: account.user != nil) { _, signedIn in if signedIn { dismiss() } }
    }
}

/// Both ways to sign in, and what went wrong.
struct SignInButtons: View {
    @Environment(Account.self) private var account
    /// The sign-in that is running.
    @State private var busy: Account.Provider?
    @State private var problem: LocalizedStringKey?

    var body: some View {
        VStack(spacing: 12) {
            if AppConfig.googleClientID != nil {
                button("Continue with Google", icon: Image(.google), provider: .google)
            }
            button("Continue with GitHub", icon: Image(.gitHub), provider: .github)
            Group {
                if let problem {
                    Label(problem, systemImage: "exclamationmark.triangle").foregroundStyle(Color.skip)
                } else {
                    Text("New here? This creates your account.").foregroundStyle(.secondary)
                }
            }
            .font(.footnote)
            .multilineTextAlignment(.center)
            .padding(.top, 4)
        }
    }

    private func button(_ title: LocalizedStringKey, icon: Image, provider: Account.Provider) -> some View {
        Button { signIn(with: provider) } label: {
            Group {
                if busy == provider {
                    BusyLabel("Signing in …", isBusy: true)
                } else {
                    Label { Text(title) } icon: { icon.resizable().scaledToFit().frame(width: 20, height: 20) }
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .controlSize(.extraLarge)
        // The pressed button stays bright, so it is clear which one is working.
        .disabled(busy != nil && busy != provider)
    }

    private func signIn(with provider: Account.Provider) {
        guard busy == nil else { return }
        busy = provider
        problem = nil
        Task {
            do throws(Account.SignInError) {
                try await account.signIn(with: provider)
            } catch {
                problem = switch error {
                case .cancelled: nil
                case .offline: "No connection. Check your internet and try again."
                case .usesOtherProvider: "This email address already uses the other sign-in. Try that one."
                case .failed: "Signing in didn’t work. Please try again."
                }
                // After a success the sheet closes.
                busy = nil
            }
        }
    }
}
