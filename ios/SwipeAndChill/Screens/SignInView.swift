import SwiftUI

/// Google or GitHub, as in the browser. Signing in for the first time creates the account.
struct SignInView: View {
    @Environment(Account.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var isBusy = false
    @State private var problem: LocalizedStringKey?
    @State private var height: CGFloat = 260

    var body: some View {
        NavigationStack {
            ScrollView {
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
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 + 80 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .disabled(isBusy)
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
                if isBusy { ToolbarItem(placement: .confirmationAction) { ProgressView() } }
            }
        }
        .presentationDetents([.height(height), .large])
        .onChange(of: account.user != nil) { _, signedIn in if signedIn { dismiss() } }
    }

    private func button(_ title: LocalizedStringKey, icon: Image, provider: Account.Provider) -> some View {
        Button { signIn(with: provider) } label: {
            Label { Text(title) } icon: { icon.resizable().scaledToFit().frame(width: 20, height: 20) }
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .controlSize(.extraLarge)
    }

    private func signIn(with provider: Account.Provider) {
        isBusy = true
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
            }
            isBusy = false
        }
    }
}
