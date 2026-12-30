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
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                StepBar(step: step.rawValue + 1, count: 3)
                switch step {
                case .mood: MoodStep(moods: $preferences.moods)
                case .what: WhatStep(preferences: $preferences)
                case .fine: FineStep(preferences: $preferences)
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
            .readableWidth(760)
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

/// How far along the questions are.
struct StepBar: View {
    let step: Int
    let count: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { index in
                Capsule().fill(index < step ? Color.brandFill : Color(.tertiarySystemFill)).frame(height: 6)
            }
        }
        // The title already says it.
        .accessibilityHidden(true)
    }
}

private struct MoodStep: View {
    @Binding var moods: [String]
    @ScaledMetric private var tileWidth = 150

    var body: some View {
        Text("Up to \(Catalog.maxMoods) moods, or just move on.").foregroundStyle(.secondary)
            .navigationTitle("What’s the mood?")
        LazyVGrid(columns: [GridItem(.adaptive(minimum: tileWidth), spacing: 12)], spacing: 12) {
            ForEach(Array(Catalog.moods.enumerated()), id: \.element.id) { index, mood in
                let isOn = moods.contains(mood.id)
                ChoiceCard(isSelected: isOn, fill: mood.color, tilt: index.isMultiple(of: 2) ? -2.5 : 2) {
                    moods.toggle(mood.id, limit: Catalog.maxMoods)
                } content: {
                    MoodTile(mood: mood, isSelected: isOn)
                }
                .disabled(!isOn && moods.count >= Catalog.maxMoods)
            }
        }
    }
}

private struct MoodTile: View {
    let mood: Catalog.Option
    let isSelected: Bool

    var body: some View {
        Text(mood.label).font(.headline)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .bottomLeading)
            .padding(.leading, 16).padding(.bottom, 14)
            .overlay(alignment: .topTrailing) {
                Image(systemName: mood.symbol)
                    .symbolVariant(isSelected ? .fill : .none)
                    .symbolEffect(.bounce, value: isSelected)
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(isSelected ? Color.black.opacity(0.8) : mood.color)
                    .rotationEffect(.degrees(8))
                    .padding(14)
            }
            .overlay(alignment: .topLeading) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill").font(.title2).padding(14)
                }
            }
            .foregroundStyle(isSelected ? Color.black.opacity(0.85) : Color.primary)
            .accessibilityElement(children: .combine)
    }
}

private struct WhatStep: View {
    @Binding var preferences: Preferences

    var body: some View {
        HStack(spacing: 10) {
            format("Any", symbol: "sparkles", .any)
            format("Movie", symbol: "film", .movie)
            format("Series", symbol: "tv", .tv)
        }
        .navigationTitle("What should it be?")
        FilterSection("Genres, up to \(Catalog.maxGenres)") {
            FlowLayout {
                ForEach(Catalog.genres) { genre in
                    let isOn = preferences.genres.contains(genre.id)
                    Toggle(isOn: Binding { isOn } set: { _ in preferences.genres.toggle(genre.id, limit: Catalog.maxGenres) }) {
                        Text(genre.label)
                    }
                    .toggleStyle(ChipToggleStyle())
                    .disabled(!isOn && preferences.genres.count >= Catalog.maxGenres)
                }
            }
        }
    }

    private func format(_ title: LocalizedStringKey, symbol: String, _ media: Preferences.Media) -> some View {
        let isOn = preferences.media == media
        return ChoiceCard(isSelected: isOn) { preferences.media = media } content: {
            IconTile(title: title, symbol: symbol, size: 30, isSelected: isOn)
        }
    }
}

/// A symbol above a word.
private struct IconTile: View {
    let title: LocalizedStringKey
    let symbol: String
    let size: CGFloat
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).symbolVariant(isSelected ? .fill : .none)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(isSelected ? Color.white : Color.warm)
                .frame(maxHeight: .infinity, alignment: .bottom)
            Text(title).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
        }
        .padding(.horizontal, 6).padding(.vertical, 14)
        .frame(maxWidth: .infinity).frame(height: 112)
    }
}

private struct FilterSection<Content: View>: View {
    let title: LocalizedStringKey
    let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            content
        }
    }
}

private struct FineStep: View {
    @Binding var preferences: Preferences

    var body: some View {
        Text("All optional.").foregroundStyle(.secondary)
            .navigationTitle("Anything else?")
        if preferences.media != .tv {
            FilterSection("Movie length") {
                HStack(spacing: 10) {
                    length("Up to 1½ h", size: 24, .short)
                    length("Up to 2 h", size: 32, .normal)
                    length("Over 2 h", size: 40, .epic)
                }
            }
        }
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Released").font(.headline)
                Spacer()
                Text(verbatim: "\(preferences.releaseFrom) – \(preferences.releaseTo)")
                    .font(.headline.monospacedDigit()).foregroundStyle(Color.warm)
                    .lineLimit(1).minimumScaleFactor(0.5)
            }
            .accessibilityHidden(true)
            YearRange(from: $preferences.releaseFrom, to: $preferences.releaseTo, bounds: Catalog.firstReleaseYear...Catalog.currentYear)
        }
        choice("Rating", $preferences.rating) {
            Text("Any").tag(Preferences.Rating.any)
            Text("Decent").tag(Preferences.Rating.average)
            Text("Top").tag(Preferences.Rating.top)
        }
        choice("Popularity", $preferences.notability) {
            Text("Any").tag(Preferences.Notability.any)
            Text("Mainstream").tag(Preferences.Notability.mainstream)
            Text("Hidden gem").tag(Preferences.Notability.gem)
        }
        choice("Age rating", $preferences.contentLevel) {
            Text("Any").tag(Preferences.ContentLevel.any)
            Text("Up to 6").tag(Preferences.ContentLevel.family)
            Text("Up to 12").tag(Preferences.ContentLevel.normal)
            Text("16 and over").tag(Preferences.ContentLevel.adult)
        }
        FilterSection("Absolutely not") {
            FlowLayout {
                ForEach(Catalog.dealbreakers) { item in
                    Toggle(isOn: Binding { preferences.dealbreakers.contains(item.id) } set: { _ in preferences.dealbreakers.toggle(item.id) }) {
                        Text(item.label)
                    }
                    .toggleStyle(ChipToggleStyle(symbol: "xmark"))
                }
            }
        }
    }

    /// Popcorn in three sizes. Tapping the chosen one again takes it back.
    private func length(_ title: LocalizedStringKey, size: CGFloat, _ runtime: Preferences.Runtime) -> some View {
        let isOn = preferences.runtime == runtime
        return ChoiceCard(isSelected: isOn) { preferences.runtime = isOn ? .any : runtime } content: {
            IconTile(title: title, symbol: "popcorn", size: size, isSelected: isOn)
        }
    }

    private func choice(_ title: LocalizedStringKey, _ selection: Binding<some Hashable>, @ViewBuilder options: () -> some View) -> some View {
        FilterSection(title) {
            Picker(title, selection: selection, content: options).pickerStyle(.segmented).labelsHidden()
        }
    }
}

/// Two handles on one line.
private struct YearRange: View {
    @Binding var from: Int
    @Binding var to: Int
    let bounds: ClosedRange<Int>
    @State private var movesStart: Bool?

    private let handle: CGFloat = 28

    var body: some View {
        GeometryReader { proxy in
            let track = proxy.size.width - handle
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.tertiarySystemFill)).frame(height: 6)
                Capsule().fill(Color.brandFill)
                    .frame(width: position(to, on: track) - position(from, on: track) + handle, height: 6)
                    .offset(x: position(from, on: track))
                knob("From year", $from, in: bounds.lowerBound...to).offset(x: position(from, on: track))
                knob("To year", $to, in: from...bounds.upperBound).offset(x: position(to, on: track))
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(HorizontalPan { x, translation in
                move(to: x, translation: translation, on: track)
            } ended: {
                movesStart = nil
            })
        }
        .frame(height: 44)
    }

    private func position(_ year: Int, on track: CGFloat) -> CGFloat {
        track * CGFloat(year - bounds.lowerBound) / CGFloat(bounds.count - 1)
    }

    private func knob(_ label: LocalizedStringKey, _ year: Binding<Int>, in range: ClosedRange<Int>) -> some View {
        Circle().fill(.white).shadow(color: .black.opacity(0.25), radius: 3, y: 1).frame(width: handle, height: handle)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(Text(verbatim: String(year.wrappedValue)))
            .accessibilityAdjustableAction { direction in
                let next = year.wrappedValue + (direction == .increment ? 1 : -1)
                if range.contains(next) { year.wrappedValue = next }
            }
    }

    /// Moves the closer handle. If both are in the same place, the direction decides.
    private func move(to x: CGFloat, translation: CGFloat, on track: CGFloat) {
        let start = x - translation - handle / 2
        let toStart = abs(start - position(from, on: track)), toEnd = abs(start - position(to, on: track))
        let isStart = movesStart ?? (from == to ? translation < 0 : toStart < toEnd)
        movesStart = isStart
        let share = min(1, max(0, (x - handle / 2) / track))
        let year = bounds.lowerBound + Int((share * CGFloat(bounds.count - 1)).rounded())
        if isStart { from = min(year, to) } else { to = max(year, from) }
    }
}

/// A sideways drag. Unlike `DragGesture` it leaves vertical ones to the page, so it still scrolls.
private struct HorizontalPan: UIGestureRecognizerRepresentable {
    let moved: (_ x: CGFloat, _ translation: CGFloat) -> Void
    let ended: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .began, .changed: moved(context.converter.localLocation.x, context.converter.localTranslation?.x ?? 0)
        default: ended()
        }
    }
}
