import SwiftUI

/// The end of a round, on one device or in a room.
struct ResultView<Actions: View>: View {
    let outcome: Outcome
    var showScore = true
    /// Buttons for what comes next.
    @ViewBuilder let actions: Actions
    @State private var detail: TitlePreview?
    @State private var isRevealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch outcome.kind {
            case .final: if let card = outcome.items.first { match(card) }
            case .close: close
            case .empty:
                ContentUnavailableView {
                    Label("Nothing found", systemImage: "magnifyingglass")
                } description: {
                    Text("No title fits all wishes. Try fewer filters.")
                } actions: {
                    actions
                }
            }
        }
        .sheet(item: $detail) { TitleSheet(preview: $0) }
        .sensoryFeedback(.success, trigger: isRevealed) { _, new in new && outcome.kind == .final }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut : .spring(duration: 0.7, bounce: 0.3)) { isRevealed = true }
        }
    }

    private func match(_ card: ResultCard) -> some View {
        VStack(spacing: 20) {
            Text(outcome.timeUp == true ? "Time’s up! The winner:" : "It’s a match!").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Button { detail = TitlePreview(card, showScore: showScore) } label: {
                TitleCard(card: card, showScore: showScore).multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows details")
            .shadow(color: .brandFill.opacity(0.5), radius: 40)
            .scaleEffect(isRevealed || reduceMotion ? 1 : 0.8)
            .rotationEffect(.degrees(isRevealed || reduceMotion ? 0 : -5))
            .opacity(isRevealed ? 1 : 0)
            .frame(maxWidth: 400, maxHeight: .infinity)

            VStack(spacing: 10) {
                Button("Where to watch") { detail = TitlePreview(card, showScore: showScore) }.primaryAction()
                HStack(spacing: 10) {
                    ShareLink(item: card.shareURL, message: Text("Swipe&Chill match: \(card.title)"))
                        .labelStyle(.titleOnly).secondaryAction()
                    actions
                }
                .lineLimit(1).minimumScaleFactor(0.8)
            }
            .readableWidth(400)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .multilineTextAlignment(.center)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var close: some View {
        List {
            Section {
                ForEach(outcome.items) { card in
                    Button { detail = TitlePreview(card, showScore: showScore) } label: {
                        TitleRow(card: card, showScore: showScore) {}
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("So close!").font(.largeTitle.bold()).foregroundStyle(Color.primary)
                    Text("No title was a full match. These came closest.").font(.body).foregroundStyle(Color.secondary)
                }
                .textCase(nil)
                .padding(.bottom, 12)
            }
        }
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .bottomAction { actions }
    }
}

/// A title in a list.
struct TitleRow<Notes: View>: View {
    let card: ResultCard
    var showScore = false
    @ViewBuilder var notes: Notes

    private var subtitle: String {
        ([card.year.map(String.init)].compactMap(\.self) + card.genres).joined(separator: ", ")
    }

    var body: some View {
        HStack(spacing: 14) {
            RemoteImage(url: card.posterUrl).frame(width: 60, height: 90).clipShape(.rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(card.title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                if showScore {
                    Text("\(card.matchScore)% match").font(.subheadline.bold()).foregroundStyle(Color.like)
                }
                HStack(spacing: 10) { notes }.font(.footnote).foregroundStyle(.secondary)
            }
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension ResultCard {
    /// A page anyone can open in the browser.
    var shareURL: URL {
        AppConfig.apiBaseURL.appending(path: "m/\(mediaType.rawValue)/\(tmdbID)")
            .appending(queryItems: [URLQueryItem(name: "s", value: String(matchScore))])
    }
}
