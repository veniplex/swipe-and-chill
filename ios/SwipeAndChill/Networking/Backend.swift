import FirebaseAuth
import FirebaseCore
import FirebaseFirestore

/// The Firebase project shared with the web app. Without one the app works
/// without accounts, and rooms rely on polling.
enum Backend {
    /// Sets Firebase up on first use.
    static let isConfigured: Bool = {
        guard !AppConfig.firebaseAPIKey.isEmpty, !AppConfig.firebaseProjectID.isEmpty else { return false }
        // 1:<sender id>:ios:<hash>
        let parts = AppConfig.firebaseAppID.split(separator: ":")
        guard parts.count == 4 else { return false }

        let options = FirebaseOptions(googleAppID: AppConfig.firebaseAppID, gcmSenderID: String(parts[1]))
        options.apiKey = AppConfig.firebaseAPIKey
        options.projectID = AppConfig.firebaseProjectID
        FirebaseApp.configure(options: options)
        // GitHub only ever returns to one address, so the app signs in through the
        // website's, see web/src/hooks.server.ts.
        Auth.auth().customAuthDomain = AppConfig.apiBaseURL.host()
        #if DEBUG
        if AppConfig.usesFirebaseEmulator {
            Auth.auth().useEmulator(withHost: "127.0.0.1", port: 9099)
            let settings = Firestore.firestore().settings
            settings.host = "127.0.0.1:8080"
            settings.isSSLEnabled = false
            Firestore.firestore().settings = settings
        }
        #endif
        return true
    }()
}
