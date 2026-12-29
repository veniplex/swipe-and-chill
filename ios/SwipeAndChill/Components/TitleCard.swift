import SwiftUI

/// A title as a poster with its key facts, 2:3.
struct TitleCard: View {
    let card: ResultCard
    var showScore = true

    var body: some View {
        RemoteImage(url: card.posterUrl, alignment: .top)
            .overlay {
                LinearGradient(
                    stops: [.init(color: .clear, location: 0.35), .init(color: .black.opacity(0.75), location: 0.66), .init(color: .black, location: 0.95)],
                    startPoint: .top, endPoint: .bottom
                )
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(card.title).font(.title.bold()).lineLimit(3)
                    TitleFacts(mediaType: card.mediaType, year: card.year, rating: card.rating)
                        .font(.subheadline.weight(.medium))
                    if !card.genres.isEmpty {
                        Text(card.genres.joined(separator: ", "))
                            .font(.subheadline.weight(.medium)).foregroundStyle(Color.warm)
                    }
                    if !card.overview.isEmpty {
                        Text(card.overview).font(.subheadline).foregroundStyle(.white.opacity(0.85)).lineLimit(2)
                    }
                }
                .foregroundStyle(.white)
                .padding(20)
                .minimumScaleFactor(0.7)
            }
            .overlay(alignment: .topTrailing) {
                if showScore { ScoreBadge(score: card.matchScore).padding(14) }
            }
            // The placeholder is translucent, the card behind must not show through.
            .background(Color(.secondarySystemBackground))
            .aspectRatio(2 / 3, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 28))
            // White on a dark poster in both appearances.
            .environment(\.colorScheme, .dark)
            // The sheet behind the card has everything in full size.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .accessibilityElement(children: .combine)
    }
}

struct TitleFacts: View {
    let mediaType: MediaType
    let year: Int?
    var runtime: Int?
    let rating: Double

    var body: some View {
        HStack(spacing: 12) {
            Text(mediaType == .movie ? "Movie" : "Series")
            if let year { Text(year, format: .number.grouping(.never)) }
            if let runtime { Text("\(runtime) min") }
            HStack(spacing: 4) {
                Image(systemName: "star.fill").imageScale(.small)
                Text(rating, format: .number.precision(.fractionLength(1)))
            }
            .accessibilityElement()
            .accessibilityLabel("Rated \(rating.formatted(.number.precision(.fractionLength(1)))) out of 10")
        }
    }
}

struct ScoreBadge: View {
    let score: Int

    var body: some View {
        Text("\(score)% match")
            .font(.subheadline.bold().monospacedDigit())
            .foregroundStyle(Color.like)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(.black.opacity(0.75), in: .capsule)
    }
}
