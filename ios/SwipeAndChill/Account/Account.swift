import Foundation
import Observation
import Supabase

/// The signed-in user. The same account works in the browser.
@Observable
final class Account {
    struct User: Equatable {
        let id: UUID
        let email: String
        let name: String
    }

    private(set) var user: User?
    @ObservationIgnored private let library: Library

    init(library: Library) {
        self.library = library
    }

    static var isAvailable: Bool { supabase != nil }

    /// Follows sign-ins and sign-outs for as long as the app runs.
    func observe() async {
        guard let supabase else { return }
        for await (event, session) in supabase.auth.authStateChanges {
            guard [.initialSession, .signedIn, .signedOut, .userDeleted].contains(event) else { continue }
            user = session.map(\.user).map { user in
                let email = user.email ?? ""
                let fullName = user.userMetadata["full_name"]?.stringValue
                return User(id: user.id, email: email, name: fullName ?? String(email.prefix { $0 != "@" }))
            }
            await library.attach(to: user?.id, fallbackName: user?.name ?? "")
        }
    }

    func sendCode(to email: String) async throws {
        try await supabase?.auth.signInWithOTP(email: email)
    }

    func verify(code: String, for email: String) async throws {
        try await supabase?.auth.verifyOTP(email: email, token: code, type: .email)
    }

    func signInWithGoogle() async throws {
        try await supabase?.auth.signInWithOAuth(provider: .google, redirectTo: AppConfig.authCallback)
    }

    func signOut() async {
        // Local scope: the browser stays signed in, and it works offline.
        try? await supabase?.auth.signOut(scope: .local)
    }

    /// Signs out here if the account was deleted on another device. The stored
    /// session alone would keep looking valid for up to an hour.
    func checkStillExists() async {
        guard let supabase, supabase.auth.currentSession != nil else { return }
        do {
            _ = try await supabase.auth.user()
        } catch let error as AuthError where [.userNotFound, .sessionNotFound].contains(error.errorCode) {
            await signOut()
        } catch {
            // Offline, for example. Nothing to conclude from that.
        }
    }

    /// Deletes the account and everything in it, on the server and here.
    func delete() async throws {
        guard let supabase else { return }
        try await API.shared.deleteAccount(accessToken: supabase.auth.session.accessToken)
        await signOut()
    }
}
