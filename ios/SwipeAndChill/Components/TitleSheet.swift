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
}

struct TitleSheet: View {
    let preview: TitlePreview
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var detail: TitleDetail?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    RemoteImage(url: detail?.backdropUrl ?? preview.posterUrl)
                        .aspectRatio(16 / 9, contentMode: .fit)
                    content.padding(20)
                }
                .readableWidth(700)
            }
            .ignoresSafeArea(edges: .top)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button(role: .close) { dismiss() } }
            }
        }
        .presentationDetents([.large])
        .task { await load() }
    }

    @ViewBuilder private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(detail?.title ?? preview.title).font(.title.bold()).accessibilityAddTraits(.isHeader)
            if let detail {
                if let score = preview.score {
                    Text("\(score)% match").font(.subheadline.bold()).foregroundStyle(Color.like)
                }
                TitleFacts(mediaType: preview.mediaType, year: detail.year, runtime: detail.runtime, rating: detail.rating)
                    .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                Text(detail.genres.joined(separator: ", "))
                    .font(.subheadline.weight(.medium)).foregroundStyle(Color.warm)
                Text(detail.overview).padding(.top, 8)
                if !detail.providers.isEmpty { providers(detail.providers) }
                links(detail).padding(.top, 20)
            } else if failed {
                Text("Couldn’t load the details.").foregroundStyle(.secondary)
                Button("Try again") { Task { await load() } }
            } else {
                placeholder
            }
        }
    }

    private var placeholder: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: String(repeating: "x", count: 22)).font(.subheadline)
            Text(verbatim: String(repeating: "x", count: 16)).font(.subheadline)
            Text(verbatim: String(repeating: "xxxxxxx ", count: 24)).padding(.top, 8)
            Capsule().fill(Color(.secondarySystemFill)).frame(height: 50).padding(.top, 20)
            Capsule().fill(Color(.secondarySystemFill)).frame(height: 50)
        }
        .skeleton()
    }

    private func providers(_ providers: [StreamingProvider]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Included with").font(.headline)
            ForEach(providers) { provider in
                Label { Text(provider.name) } icon: { ProviderLogo(provider: provider) }
            }
        }
        .padding(.top, 16)
    }

    private func links(_ detail: TitleDetail) -> some View {
        VStack(spacing: 10) {
            if let url = detail.watchUrl {
                Button("Where to watch", systemImage: "tv") { openURL(url) }.primaryAction()
            }
            if let url = detail.trailerUrl {
                Button("Trailer", systemImage: "play") { openURL(url) }.secondaryAction()
            }
            Button("View on TMDB", systemImage: "arrow.up.right") { openURL(detail.tmdbUrl) }.secondaryAction()
        }
    }

    private func load() async {
        failed = false
        do {
            detail = try await API.shared.detail(preview.mediaType, preview.tmdbID)
        } catch {
            failed = !Task.isCancelled
        }
    }
}
