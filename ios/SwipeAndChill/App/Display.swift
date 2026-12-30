import SwiftUI

/// How the app looks and which language it speaks, as chosen in the settings.
@Observable
final class Display {
    enum Theme: String, CaseIterable {
        case system, light, dark

        var colorScheme: ColorScheme? {
            switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
            }
        }

        var label: LocalizedStringKey {
            switch self {
            case .system: "System"
            case .light: "Light mode"
            case .dark: "Dark mode"
            }
        }
    }

    var theme = Theme(rawValue: UserDefaults.standard.string(forKey: "theme") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "theme") }
    }

    /// Nil follows the device. Stored where iOS keeps its own language setting for this app, so both always agree.
    var language = Display.storedLanguage {
        didSet {
            if let language {
                UserDefaults.standard.set([language], forKey: "AppleLanguages")
            } else {
                UserDefaults.standard.removeObject(forKey: "AppleLanguages")
            }
        }
    }

    var locale: Locale {
        // Read, so that views notice the change.
        _ = language
        return AppConfig.locale
    }

    private static var storedLanguage: String? {
        // Only the app's own value: the standard defaults also contain the device's languages.
        let own = UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")
        return (own?["AppleLanguages"] as? [String])?.first.map { $0.hasPrefix("de") ? "de" : "en" }
    }
}
