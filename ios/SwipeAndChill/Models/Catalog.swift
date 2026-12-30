import Foundation

/// Genres, moods and limits. The ids mirror web/src/lib/constants.ts.
nonisolated enum Catalog {
    struct Option: Identifiable, Sendable {
        let id: String
        let label: LocalizedStringResource
        var symbol = ""
    }

    static let moods: [Option] = [
        Option(id: "funny", label: "Funny", symbol: "face.smiling"),
        Option(id: "thrilling", label: "Thrilling", symbol: "bolt"),
        Option(id: "romantic", label: "Romantic", symbol: "heart"),
        Option(id: "dark", label: "Dark", symbol: "moon"),
        Option(id: "cozy", label: "Cozy", symbol: "cup.and.saucer"),
        Option(id: "action", label: "Action-packed", symbol: "flame"),
        Option(id: "mindblowing", label: "Mind-blowing", symbol: "brain"),
        Option(id: "light", label: "Easy watch", symbol: "popcorn"),
        Option(id: "datenight", label: "Date night", symbol: "wineglass"),
        Option(id: "weird", label: "Weird", symbol: "hare"),
        Option(id: "epic", label: "Epic", symbol: "mountain.2"),
        Option(id: "brainoff", label: "Brain off", symbol: "zzz")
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
