import SwiftUI

struct MatchesView: View {
    @Environment(Library.self) private var library
    @State private var detail: TitlePreview?

    private var days: [(date: Date, matches: [MatchRecord])] {
        Dictionary(grouping: library.data.matches) { Calendar.current.startOfDay(for: $0.createdAt) }
            .sorted { $0.key > $1.key }
            .map { ($0.key, $0.value) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(days, id: \.date) { day in
                    Section {
                        ForEach(day.matches) { match in rows(match) }
                    } header: {
                        Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)).textCase(nil)
                    }
                }
            }
            .listSectionSpacing(.compact)
            .animation(.default, value: library.data.matches)
            .readableWidth(760)
            .background(Color(.systemGroupedBackground))
            .overlay {
                if library.data.matches.isEmpty {
                    ContentUnavailableView(
                        "No matches yet", systemImage: "heart",
                        description: Text("Your picks show up here after the first round.")
                    )
                }
            }
            .refreshable { await library.refresh() }
            .navigationTitle("Matches")
        }
        .sheet(item: $detail) { TitleSheet(preview: $0) }
    }

    private func rows(_ match: MatchRecord) -> some View {
        ForEach(match.items) { card in
            Button { detail = TitlePreview(card) } label: {
                TitleRow(card: card) {
                    if match.kind == .close { Text("So close") }
                    if match.source == .room {
                        // A Label would take the list's wide icon column.
                        HStack(spacing: 4) {
                            Image(systemName: "person.2").accessibilityHidden(true)
                            Text("Room")
                        }
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .swipeActions {
            Button("Remove", systemImage: "trash", role: .destructive) { library.removeMatch(match) }
        }
        .contextMenu {
            if let card = match.items.first { ShareLink(item: card.shareURL) }
            Button("Remove", systemImage: "trash", role: .destructive) { library.removeMatch(match) }
        }
    }
}
