import FirebaseAuth
import GoogleSignIn
import Testing
@testable import SwipeAndChill

struct AccountTests {
    /// The SDKs report `NSError`s; what they mean decides what people read.
    @Test(arguments: [
        (AuthErrors.domain, AuthErrorCode.webContextCancelled.rawValue, Account.SignInError.cancelled),
        (AuthErrors.domain, AuthErrorCode.networkError.rawValue, .offline),
        (AuthErrors.domain, AuthErrorCode.accountExistsWithDifferentCredential.rawValue, .usesOtherProvider),
        (AuthErrors.domain, AuthErrorCode.internalError.rawValue, .failed),
        (GIDSignInError.errorDomain, GIDSignInError.canceled.rawValue, .cancelled),
        ("other", AuthErrorCode.networkError.rawValue, .failed)
    ])
    func signInErrorsAreRecognised(domain: String, code: Int, expected: Account.SignInError) {
        #expect(Account.SignInError(NSError(domain: domain, code: code)) == expected)
    }
}
