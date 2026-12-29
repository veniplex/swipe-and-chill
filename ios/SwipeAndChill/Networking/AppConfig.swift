import Foundation

/// Values from Config/*.xcconfig, delivered through Info.plist.
nonisolated enum AppConfig {
    static let apiBaseURL = url("API_BASE_URL") ?? URL(string: "http://localhost:5173")!
    static let supabaseURL = url("SUPABASE_URL")
    static let supabaseKey = string("SUPABASE_ANON_KEY")
    static let googleSignIn = string("GOOGLE_SIGN_IN") == "YES"
    static let authCallback = URL(string: "swipeandchill://auth-callback")!
    static let sourceCode = URL(string: "https://github.com/veniplex/swipeandchill")!

    /// The language the app is shown in, as the API expects it.
    static var language: String {
        Bundle.main.preferredLocalizations.first?.hasPrefix("de") == true ? "de" : "en"
    }

    private static func string(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
    }

    private static func url(_ key: String) -> URL? {
        let value = string(key)
        return value.isEmpty ? nil : URL(string: value)
    }
}
