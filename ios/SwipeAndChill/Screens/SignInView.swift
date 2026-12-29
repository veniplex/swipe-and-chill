import SwiftUI

/// Email code or Google. Signing in for the first time creates the account.
struct SignInView: View {
    @Environment(Account.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var code = ""
    @State private var isCodeSent = false
    @State private var isBusy = false
    @State private var problem: LocalizedStringKey?
    @FocusState private var focus: Field?

    private enum Field { case email, code }

    var body: some View {
        NavigationStack {
            Form {
                if isCodeSent { codeSection } else { emailSection }
                if let problem {
                    Section { Label(problem, systemImage: "exclamationmark.triangle").foregroundStyle(Color.skip) }
                }
                if !isCodeSent, AppConfig.googleSignIn {
                    Section { Button("Sign in with Google", action: google) }
                }
            }
            .disabled(isBusy)
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if isBusy {
                        ProgressView()
                    } else if isCodeSent {
                        Button("Sign in", action: verify).disabled(code.count != 6)
                    } else {
                        Button("Send code", action: send).disabled(!email.contains("@"))
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { focus = .email }
        .onChange(of: account.user != nil) { _, signedIn in if signedIn { dismiss() } }
    }

    private var emailSection: some View {
        Section {
            TextField("Email address", text: $email)
                .textContentType(.emailAddress).keyboardType(.emailAddress)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .submitLabel(.send).focused($focus, equals: .email).onSubmit(send)
        } footer: {
            Text("We’ll email you a code. New here? This creates your account.")
        }
    }

    private var codeSection: some View {
        Section {
            TextField("6-digit code", text: $code)
                .font(.system(.title, design: .monospaced, weight: .bold))
                .textContentType(.oneTimeCode).keyboardType(.numberPad).focused($focus, equals: .code)
                .onAppear { focus = .code }
                .onChange(of: code) { _, new in
                    code = String(new.filter(\.isNumber).prefix(6))
                    if code.count == 6, !isBusy { verify() }
                }
            Button("Different address") {
                isCodeSent = false
                code = ""
                problem = nil
            }
        } footer: {
            Text("Code sent to \(email).")
        }
    }

    private func run(orShow message: LocalizedStringKey, _ action: @escaping () async throws -> Void) {
        isBusy = true
        problem = nil
        Task {
            do {
                try await action()
            } catch {
                problem = message
            }
            isBusy = false
            focus = isCodeSent ? .code : .email
        }
    }

    private func send() {
        guard email.contains("@") else { return }
        email = email.trimmed
        run(orShow: "Couldn’t send the code. Check the address and try again in a moment.") {
            try await account.sendCode(to: email)
            isCodeSent = true
        }
    }

    private func verify() {
        run(orShow: "That code is wrong or has expired.") {
            do { try await account.verify(code: code, for: email) } catch { code = ""; throw error }
        }
    }

    private func google() {
        run(orShow: "Signing in with Google didn’t work.") { try await account.signInWithGoogle() }
    }
}
