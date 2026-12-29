import Foundation

/// What one player is in the mood for.
nonisolated struct Preferences: Codable, Hashable, Sendable {
    enum Media: String, Codable, CaseIterable, Sendable { case any, movie, tv }
    enum Runtime: String, Codable, CaseIterable, Sendable { case any, short, normal, epic }
    enum Rating: String, Codable, CaseIterable, Sendable { case any, average, top }
    enum Notability: String, Codable, CaseIterable, Sendable { case any, mainstream, gem }
    enum ContentLevel: String, Codable, CaseIterable, Sendable { case any, family, normal, adult }

    var media = Media.any
    var moods: [String] = []
    var genres: [String] = []
    var runtime = Runtime.any
    var releaseFrom = Catalog.defaultReleaseStart
    var releaseTo = Catalog.currentYear
    var contentLevel = ContentLevel.any
    var watchLanguage = AppConfig.language
    var notability = Notability.any
    var rating = Rating.any
    var dealbreakers: [String] = []
    var chaos = false
}

extension Array where Element == String {
    /// Adds or removes an id, ignoring additions beyond `limit`.
    mutating func toggle(_ id: String, limit: Int = .max) {
        if let index = firstIndex(of: id) {
            remove(at: index)
        } else if count < limit {
            append(id)
        }
    }
}
