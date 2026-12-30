import SwiftUI

/// Genres, moods and limits. The ids mirror web/src/lib/constants.ts.
nonisolated enum Catalog {
    struct Option: Identifiable, Sendable {
        let id: String
        let label: LocalizedStringResource
        var symbol = ""
        /// Fills the tile once chosen; dark text stays readable on it.
        var color = Color.clear
    }

    static let moods: [Option] = [
        Option(id: "funny", label: "Funny", symbol: "face.smiling", color: Color(red: 1.00, green: 0.82, blue: 0.40)),
        Option(id: "thrilling", label: "Thrilling", symbol: "bolt", color: Color(red: 1.00, green: 0.60, blue: 0.44)),
        Option(id: "romantic", label: "Romantic", symbol: "heart", color: Color(red: 1.00, green: 0.48, blue: 0.65)),
        Option(id: "dark", label: "Dark", symbol: "moon", color: Color(red: 0.66, green: 0.64, blue: 1.00)),
        Option(id: "cozy", label: "Cozy", symbol: "cup.and.saucer", color: Color(red: 0.91, green: 0.71, blue: 0.54)),
        Option(id: "action", label: "Action-packed", symbol: "flame", color: Color(red: 1.00, green: 0.50, blue: 0.40)),
        Option(id: "mindblowing", label: "Mind-blowing", symbol: "brain", color: Color(red: 0.50, green: 0.83, blue: 1.00)),
        Option(id: "light", label: "Easy watch", symbol: "popcorn", color: Color(red: 0.56, green: 0.88, blue: 0.69)),
        Option(id: "datenight", label: "Date night", symbol: "wineglass", color: Color(red: 0.95, green: 0.63, blue: 0.82)),
        Option(id: "weird", label: "Weird", symbol: "hare", color: Color(red: 0.78, green: 0.89, blue: 0.42)),
        Option(id: "epic", label: "Epic", symbol: "mountain.2", color: Color(red: 0.62, green: 0.72, blue: 1.00)),
        Option(id: "brainoff", label: "Brain off", symbol: "zzz", color: Color(red: 0.72, green: 0.88, blue: 0.91))
    ]

    static let genres: [Option] = [
        Option(id: "action", label: "Action"),
        Option(id: "comedy", label: "Comedy"),
        Option(id: "thriller", label: "Thriller"),
        Option(id: "horror", label: "Horror"),
        Option(id: "scifi", label: "Sci-Fi"),
        Option(id: "fantasy", label: "Fantasy"),
        Option(id: "drama", label: "Drama"),
        Option(id: "romance", label: "Romance"),
        Option(id: "animation", label: "Animation"),
        Option(id: "crime", label: "Crime"),
        Option(id: "documentary", label: "Documentary"),
        Option(id: "mystery", label: "Mystery"),
        Option(id: "adventure", label: "Adventure"),
        Option(id: "family", label: "Family")
    ]

    static let dealbreakers: [Option] = [
        Option(id: "no_horror", label: "No horror"),
        Option(id: "no_docs", label: "No documentaries"),
        Option(id: "no_long", label: "Nothing over 2½ hours"),
        Option(id: "no_pre2000", label: "Nothing before 2000")
    ]

    static let maxPlayers = 6
    static let maxMoods = 3
    static let maxGenres = 3
    /// A round deals more once somebody has fewer cards than this left.
    static let refillBelow = 5
    /// Minutes a host can limit a round to.
    static let timeLimits = [3, 5, 10]
    static let codeLength = 6
    static let maxNameLength = 24
    static let firstReleaseYear = 1920
    static let defaultReleaseStart = 1990
    static var currentYear: Int { Calendar(identifier: .gregorian).component(.year, from: .now) }
}
