import FirebaseAuth
import GoogleSignIn
import Observation
import UIKit

/// The signed-in user. The same account works in the browser.
@Observable
final class Account {
    struct User: Equatable {
        let id: String
        /// GitHub accounts can keep theirs private.
        let email: String?
        let name: String
    }

    enum Provider { case google, github }

    enum SignInError: Error {
        case cancelled, offline, usesOtherProvider, failed

        init(_ error: any Error) {
            if let error = error as? SignInError {
                self = error
            } else if case GIDSignInError.canceled = error {
                self = .cancelled
            } else {
                self = switch AuthErrorCode(reportedBy: error) {
                case .webContextCancelled: .cancelled
                case .networkError: .offline
                case .accountExistsWithDifferentCredential: .usesOtherProvider
                default: .failed
                }
            }
        }
    }

    private(set) var user: User?
    @ObservationIgnored private let library: Library

    init(library: Library) {
        self.library = library
    }

    static var isAvailable: Bool { Backend.isConfigured }

    /// Follows sign-ins and sign-outs for as long as the app runs.
    func observe() async {
        guard Backend.isConfigured else { return }
        let (users, continuation) = AsyncStream<User?>.makeStream()
        let listener = Auth.auth().addStateDidChangeListener { _, user in continuation.yield(user.map(User.init)) }
        defer { Auth.auth().removeStateDidChangeListener(listener) }
        for await user in users {
            self.user = user
            await library.attach(to: user?.id, fallbackName: user?.name ?? "")
        }
    }

    func signIn(with provider: Provider) async throws(SignInError) {
        guard Backend.isConfigured else { throw .failed }
        do {
            let credential = switch provider {
            case .google: try await googleCredential()
            case .github: try await OAuthProvider(providerID: "github.com").credential(with: nil)
            }
            try await Auth.auth().signIn(with: credential)
        } catch {
            throw SignInError(error)
        }
    }

    private func googleCredential() async throws -> AuthCredential {
        guard let clientID = AppConfig.googleClientID, let presenter = UIApplication.shared.topViewController else {
            throw SignInError.failed
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        let user = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter).user
        guard let token = user.idToken?.tokenString else { throw SignInError.failed }
        return GoogleAuthProvider.credential(withIDToken: token, accessToken: user.accessToken.tokenString)
    }

    /// Whether the link was the way back from Google or GitHub.
    static func handle(_ url: URL) -> Bool {
        guard Backend.isConfigured else { return false }
        return Auth.auth().canHandle(url) || GIDSignIn.sharedInstance.handle(url)
    }

    func signOut() {
        guard Backend.isConfigured else { return }
        GIDSignIn.sharedInstance.signOut()
        try? Auth.auth().signOut()
    }

    /// Signs out here if the account was deleted on another device. The stored
    /// session alone would keep looking valid for up to an hour.
    func checkStillExists() async {
        guard Backend.isConfigured, let user = Auth.auth().currentUser else { return }
        do {
            try await user.reload()
        } catch {
            switch AuthErrorCode(reportedBy: error) {
            case .userNotFound, .userTokenExpired, .userDisabled: signOut()
            default: break // Offline, for example. Nothing to conclude from that.
            }
        }
    }

    /// Deletes the account and everything in it, on the server and here.
    func delete() async throws {
        guard Backend.isConfigured, let user = Auth.auth().currentUser else { return }
        try await API.shared.deleteAccount(accessToken: user.getIDToken())
        signOut()
    }
}

private extension AuthErrorCode {
    /// Firebase reports plain `NSError`s, which never match the cases of this enum directly.
    init?(reportedBy error: any Error) {
        let error = error as NSError
        guard error.domain == AuthErrors.domain else { return nil }
        self.init(rawValue: error.code)
    }
}

private extension Account.User {
    init(_ user: FirebaseAuth.User) {
        let profile = user.providerData.first
        id = user.uid
        email = user.email ?? profile?.email
        name = [user.displayName, profile?.displayName, email.map { String($0.prefix { $0 != "@" }) }]
            .compactMap(\.self).first { !$0.isBlank } ?? ""
    }
}

private extension UIApplication {
    /// Where Google's sign-in appears: on top of whatever is open.
    var topViewController: UIViewController? {
        let windows = connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        var top = windows.first?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
