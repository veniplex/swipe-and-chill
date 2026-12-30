import SwiftUI

/// What the sheet needs before the details have loaded.
struct TitlePreview: Identifiable, Hashable {
    let tmdbID: Int
    let mediaType: MediaType
    let title: String
    let posterUrl: URL?
    var score: Int?

    var id: String { "\(mediaType.rawValue):\(tmdbID)" }

    init(_ card: ResultCard, showScore: Bool = true) {
        tmdbID = card.tmdbID
        mediaType = card.mediaType
        title = card.title
        posterUrl = card.posterUrl
        score = showScore ? card.matchScore : nil
    }

    init(_ hidden: HiddenTitle) {
        tmdbID = hidden.tmdbID
        mediaType = hidden.mediaType
        title = hidden.title
        posterUrl = hidden.posterUrl
    }

    init(_ similar: TitleDetail.SimilarTitle) {
        tmdbID = similar.id
        mediaType = similar.mediaType
        title = similar.title
        posterUrl = similar.posterUrl
    }
}

struct TitleSheet: View {
    let preview: TitlePreview
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TitlePage(preview: preview) { dismiss() }
                // Similar titles open on top.
                .navigationDestination(for: TitlePreview.self) { TitlePage(preview: $0) { dismiss() } }
        }
        .presentationDetents([.large])
        // The picture fades into it; the sheet's own glass would leave an edge.
        .presentationBackground(Color(.systemBackground))
    }
}

/// Everything about one title.
private struct TitlePage: View {
    let preview: TitlePreview
    /// Closes the whole sheet, also from a similar title.
    let close: () -> Void
    /// Opens inside the app. Outside, iOS would pause the app and with it a room.
    @State private var page: WebPage?
    @State private var detail: TitleDetail?
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                RemoteImage(url: detail == nil ? preview.posterUrl : detail?.backdropUrl ?? preview.posterUrl)
                    .frame(height: 340)
                    .overlay {
                        LinearGradient(
                            stops: [.init(color: .clear, location: 0.3), .init(color: Color(.systemBackground).opacity(0.75), location: 0.72), .init(color: Color(.systemBackground), location: 1)],
                            startPoint: .top, endPoint: .bottom
                        )
                    }
                VStack(alignment: .leading, spacing: 28) {
                    header
                    if let detail {
                        content(detail)
                    } else if failed {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Couldn’t load the details.").foregroundStyle(.secondary)
                            Button("Try again") { Task { await load() } }
                        }
                    } else {
                        placeholder
                    }
                    source
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
                .padding(.top, -130)
            }
            .readableWidth(700)
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button(role: .close) { close() } }
        }
        .sheet(item: $page) { SafariView(url: $0.url).ignoresSafeArea() }
        .task { await load() }
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: 16) {
            RemoteImage(url: preview.posterUrl)
                .frame(width: 112, height: 168)
                .clipShape(.rect(cornerRadius: 16))
                .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
            VStack(alignment: .leading, spacing: 6) {
                Text(detail?.title ?? preview.title).font(.title.bold()).minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                if let tagline = detail?.tagline { Text(tagline).font(.subheadline).foregroundStyle(.secondary) }
            }
            .padding(.bottom, 4)
        }
    }

    @ViewBuilder private func content(_ detail: TitleDetail) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            FlowLayout(spacing: 8) {
                Text(preview.mediaType == .movie ? "Movie" : "Series").pill()
                if let year = detail.year { Text(year, format: .number.grouping(.never)).pill() }
                if let runtime = detail.runtime { Text("\(runtime) min").pill() }
                if let seasons = detail.seasons { Text("\(seasons) seasons").pill() }
                if let certification = detail.certification { Text(verbatim: certification).pill() }
            }
            HStack(spacing: 10) {
                if let score = preview.score {
                    fact(Text(Double(score) / 100, format: .percent), label: "Match", color: .like)
                }
                fact(Text(detail.rating, format: .number.precision(.fractionLength(1))), label: "out of 10", color: .warm)
                if let votes = detail.voteCount { fact(Text(votes, format: .number), label: "Ratings", color: .primary) }
            }
            links(detail)
        }
        if !detail.providers.isEmpty {
            section("Included with") {
                FlowLayout(spacing: 18) {
                    ForEach(detail.providers) { provider in
                        HStack(spacing: 10) {
                            ProviderLogo(provider: provider, size: 40)
                            Text(provider.name)
                        }
                    }
                }
            }
        }
        section("Story") {
            if !detail.overview.isEmpty { Text(detail.overview) }
            FlowLayout(spacing: 8) { ForEach(detail.genres, id: \.self) { Text($0).pill() } }
        }
        if let cast = detail.cast, !cast.isEmpty {
            section("Cast") { shelf { ForEach(cast) { CastView(member: $0) } } }
        }
        facts(detail)
        if let similar = detail.similar, !similar.isEmpty {
            section("Similar titles") {
                shelf {
                    ForEach(similar, id: \.self) { title in
                        NavigationLink(value: TitlePreview(title)) {
                            VStack(alignment: .leading, spacing: 8) {
                                RemoteImage(url: title.posterUrl).frame(width: 112, height: 168).clipShape(.rect(cornerRadius: 14))
                                Text(title.title).font(.footnote.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading)
                            }
                            .frame(width: 112)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func links(_ detail: TitleDetail) -> some View {
        VStack(spacing: 10) {
            if let url = detail.watchUrl {
                Button("Where to watch", systemImage: "tv") { page = WebPage(url: url) }.primaryAction()
            }
            if let url = detail.trailerUrl {
                Button("Trailer", systemImage: "play") { page = WebPage(url: url) }.secondaryAction()
            }
        }
    }

    @ViewBuilder private func facts(_ detail: TitleDetail) -> some View {
        let makers = detail.makers ?? [], countries = detail.countries ?? []
        if !makers.isEmpty || !countries.isEmpty || detail.originalTitle != nil || detail.releaseDate != nil {
            section("Details") {
                VStack(spacing: 14) {
                    if !makers.isEmpty {
                        LabeledContent(preview.mediaType == .movie ? "Directed by" : "Created by", value: makers.joined(separator: ", "))
                    }
                    if let original = detail.originalTitle { LabeledContent("Original title", value: original) }
                    if !countries.isEmpty { LabeledContent("Country", value: countries.joined(separator: ", ")) }
                    if let date = detail.releaseDate {
                        LabeledContent("Released") { Text(date, format: Date.FormatStyle(date: .long, time: .omitted, timeZone: .gmt)) }
                    }
                }
                .multilineTextAlignment(.trailing)
                .padding(18)
                .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 24))
            }
        }
    }

    private var source: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
            if let detail { Button("View on TMDB") { page = WebPage(url: detail.tmdbUrl) }.font(.subheadline.weight(.medium)) }
            Text("Texts, pictures and ratings come from TMDB. This app uses the TMDB API but is not endorsed or certified by TMDB. Streaming data by JustWatch.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var placeholder: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) { ForEach(0..<3, id: \.self) { _ in Capsule().frame(width: 74, height: 32) } }
            HStack(spacing: 10) { ForEach(0..<3, id: \.self) { _ in RoundedRectangle(cornerRadius: 22).frame(height: 72) } }
            Capsule().frame(height: 50)
            Text(verbatim: String(repeating: "xxxxxxx ", count: 24)).padding(.top, 12)
        }
        .foregroundStyle(Color(.secondarySystemFill))
        .skeleton()
    }

    private func fact(_ value: Text, label: LocalizedStringKey, color: Color) -> some View {
        VStack(spacing: 2) {
            value.font(.title2.bold().monospacedDigit()).foregroundStyle(color)
            Text(label).font(.footnote).foregroundStyle(.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .padding(.horizontal, 6).padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    /// Scrolls sideways, out to the edges of the screen.
    private func shelf(@ViewBuilder content: () -> some View) -> some View {
        ScrollView(.horizontal) { HStack(alignment: .top, spacing: 12, content: content) }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .padding(.horizontal, -20)
    }

    private func load() async {
        guard detail == nil else { return }
        failed = false
        do {
            let loaded = try await API.shared.detail(preview.mediaType, preview.tmdbID)
            withAnimation(.easeOut(duration: 0.25)) { detail = loaded }
        } catch {
            failed = !Task.isCancelled
        }
    }
}

private struct CastView: View {
    let member: TitleDetail.CastMember

    var body: some View {
        VStack(spacing: 2) {
            Group {
                if member.photo == nil {
                    Image(systemName: "person.fill").font(.title).foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(.secondarySystemFill))
                } else {
                    RemoteImage(url: member.photo, alignment: .top)
                }
            }
            .frame(width: 76, height: 76).clipShape(.circle).padding(.bottom, 6)
            .accessibilityHidden(true)
            Text(member.name).font(.footnote.weight(.semibold))
            Text(member.role).font(.caption).foregroundStyle(.secondary)
        }
        .lineLimit(2).multilineTextAlignment(.center)
        .frame(width: 88)
        .accessibilityElement(children: .combine)
    }
}

private extension View {
    func pill() -> some View {
        font(.footnote.weight(.semibold)).padding(.horizontal, 13).padding(.vertical, 7)
            .background(Color(.secondarySystemBackground), in: .capsule)
    }
}
