import SwiftUI

/// Three short steps. Every one has a sensible default, so "next, next, go" works.
struct PreferenceSteps: View {
    enum Step: Int, Hashable { case mood, what, fine }

    @Binding var preferences: Preferences
    /// Number of the person answering, when several share this device.
    var person: Int?
    /// Leaves the first step. Without it, that step has no back button.
    var back: (() -> Void)?
    let leave: LeaveButton
    let done: () -> Void
    @State private var path: [Step] = []

    var body: some View {
        NavigationStack(path: $path) {
            screen(.mood)
                .toolbar {
                    if let back {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Back", systemImage: "chevron.backward", action: back)
                        }
                    }
                }
                .navigationDestination(for: Step.self) { screen($0) }
        }
        .sensoryFeedback(.selection, trigger: preferences)
    }

    @ViewBuilder private func screen(_ step: Step) -> some View {
        Group {
            switch step {
            case .mood: MoodStep(moods: $preferences.moods)
            case .what: WhatStep(preferences: $preferences)
            case .fine: FineStep(preferences: $preferences)
            }
        }
        .navigationSubtitle(subtitle(for: step))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { leave } }
        .bottomAction {
            Button(step == .fine ? "Let’s go" : "Next") {
                if let next = Step(rawValue: step.rawValue + 1) { path.append(next) } else { done() }
            }
            .primaryAction()
        }
    }

    private func subtitle(for step: Step) -> Text {
        let number = step.rawValue + 1
        return if let person { Text("Person \(person), step \(number) of 3") } else { Text("Step \(number) of 3") }
    }
}

private struct MoodStep: View {
    @Binding var moods: [String]
    @ScaledMetric private var tileWidth = 150

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Up to \(Catalog.maxMoods) moods, or just move on.").foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: tileWidth), spacing: 12)], spacing: 12) {
                    ForEach(Catalog.moods) { mood in
                        OptionTile(option: mood, isSelected: moods.contains(mood.id)) {
                            moods.toggle(mood.id, limit: Catalog.maxMoods)
                        }
                        .disabled(!moods.contains(mood.id) && moods.count >= Catalog.maxMoods)
                    }
                }
            }
            .padding(.horizontal, 20)
            .readableWidth(760)
        }
        .navigationTitle("What’s the mood?")
    }
}

private struct OptionTile: View {
    let option: Catalog.Option
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: option.symbol)
                    .symbolVariant(isSelected ? .fill : .none)
                    .font(.title2)
                    .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(Color.warm))
                    .frame(height: 28)
                Text(option.label).font(.headline).foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(isSelected ? AnyShapeStyle(Color.brandFill) : AnyShapeStyle(Color(.secondarySystemBackground)), in: .rect(cornerRadius: 22))
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct WhatStep: View {
    @Binding var preferences: Preferences

    var body: some View {
        Form {
            Section("Format") {
                Picker("Format", selection: $preferences.media) {
                    Text("Any").tag(Preferences.Media.any)
                    Text("Movie").tag(Preferences.Media.movie)
                    Text("Series").tag(Preferences.Media.tv)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section("Genres, up to \(Catalog.maxGenres)") {
                ForEach(Catalog.genres) { genre in
                    let isOn = preferences.genres.contains(genre.id)
                    Toggle(isOn: Binding { isOn } set: { _ in preferences.genres.toggle(genre.id, limit: Catalog.maxGenres) }) {
                        Text(genre.label)
                    }
                    .toggleStyle(CheckmarkToggleStyle())
                    .disabled(!isOn && preferences.genres.count >= Catalog.maxGenres)
                }
            }
        }
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("What should it be?")
    }
}

private struct FineStep: View {
    @Binding var preferences: Preferences

    private let years = Array((Catalog.firstReleaseYear...Catalog.currentYear).reversed())

    var body: some View {
        Form {
            Section {
                if preferences.media != .tv {
                    Picker("Movie length", selection: $preferences.runtime) {
                        Text("Any").tag(Preferences.Runtime.any)
                        Text("Up to 1½ h").tag(Preferences.Runtime.short)
                        Text("Up to 2 h").tag(Preferences.Runtime.normal)
                        Text("Over 2 h").tag(Preferences.Runtime.epic)
                    }
                }
                Picker("Rating", selection: $preferences.rating) {
                    Text("Any").tag(Preferences.Rating.any)
                    Text("Decent").tag(Preferences.Rating.average)
                    Text("Top").tag(Preferences.Rating.top)
                }
                Picker("Popularity", selection: $preferences.notability) {
                    Text("Any").tag(Preferences.Notability.any)
                    Text("Mainstream").tag(Preferences.Notability.mainstream)
                    Text("Hidden gem").tag(Preferences.Notability.gem)
                }
                Picker("Age rating", selection: $preferences.contentLevel) {
                    Text("Any").tag(Preferences.ContentLevel.any)
                    Text("Up to 6").tag(Preferences.ContentLevel.family)
                    Text("Up to 12").tag(Preferences.ContentLevel.normal)
                    Text("16 and over").tag(Preferences.ContentLevel.adult)
                }
            } header: {
                Text("All optional.")
            }
            Section("Released") {
                yearPicker("From year", $preferences.releaseFrom)
                yearPicker("To year", $preferences.releaseTo)
            }
            Section("Absolutely not") {
                ForEach(Catalog.dealbreakers) { item in
                    Toggle(isOn: Binding { preferences.dealbreakers.contains(item.id) } set: { _ in preferences.dealbreakers.toggle(item.id) }) {
                        Text(item.label)
                    }
                    .tint(.brandFill)
                }
            }
        }
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Anything else?")
        .onChange(of: preferences.releaseFrom) { _, from in preferences.releaseTo = max(from, preferences.releaseTo) }
        .onChange(of: preferences.releaseTo) { _, to in preferences.releaseFrom = min(to, preferences.releaseFrom) }
    }

    private func yearPicker(_ title: LocalizedStringKey, _ year: Binding<Int>) -> some View {
        Picker(title, selection: year) {
            ForEach(years, id: \.self) { Text($0, format: .number.grouping(.never)) }
        }
    }
}
