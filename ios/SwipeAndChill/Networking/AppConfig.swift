import Foundation

/// Values from Config/*.xcconfig, delivered through Info.plist.
nonisolated enum AppConfig {
    static let apiBaseURL = url("API_BASE_URL") ?? URL(string: "http://localhost:5173")!
    static let firebaseAPIKey = string("FIREBASE_API_KEY")
    static let firebaseAppID = string("FIREBASE_APP_ID")
    static let firebaseProjectID = string("FIREBASE_PROJECT_ID")
    static let usesFirebaseEmulator = string("FIREBASE_EMULATOR") == "YES"
    /// Nil until a real one is configured; signing in with Google is not offered then.
    static let googleClientID: String? = {
        let prefix = "com.googleusercontent.apps."
        let reversed = string("GOOGLE_REVERSED_CLIENT_ID")
        return reversed.hasPrefix(prefix) ? reversed.dropFirst(prefix.count) + ".apps.googleusercontent.com" : nil
    }()
    static let sourceCode = URL(string: "https://github.com/veniplex/swipeandchill")!

    /// The language the app is shown in, as the API expects it.
    static var language: String {
        let wanted = UserDefaults.standard.stringArray(forKey: "AppleLanguages")
        return Bundle.preferredLocalizations(from: ["en", "de"], forPreferences: wanted).first ?? "en"
    }

    /// Keeps the region of the device unless another language was chosen while the app runs.
    static var locale: Locale {
        Locale.current.language.languageCode?.identifier == language ? .current : Locale(identifier: language)
    }

    private static func string(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
    }

    private static func url(_ key: String) -> URL? {
        let value = string(key)
        return value.isEmpty ? nil : URL(string: value)
    }
}
