import SwiftUI

/// Cards to drag, with buttons that do the same. Right: watch it, left: not
/// tonight, up: already seen.
struct SwipeDeck: View {
    /// What is left to swipe, the first card on top.
    let cards: [ResultCard]
    var showScore = true
    let canUndo: Bool
    let decide: (ResultCard, Decision) -> Void
    let undo: () -> Void

    @State private var drag = CGSize.zero
    /// 1 when held at the upper half, -1 at the lower: the card turns around the finger.
    @State private var grip = 1.0
    @GestureState private var isHeld = false
    @State private var lastMove = Date.distantPast
    /// Cards in the air, the first one thrown first. The next can be swiped meanwhile.
    @State private var thrown: [Throw] = []
    /// Where cards left, so that undo brings them back from there.
    @State private var exits: [String: CGSize] = [:]
    @State private var throwCount = 0
    @State private var cardHeight = 500.0
    @State private var detail: TitlePreview?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let settle = Animation.spring(duration: 0.38, bounce: 0.28)

    private struct Throw: Identifiable {
        let card: ResultCard
        let decision: Decision
        let fling: Fling
        let turn: Double
        var isDecided = false
        var id: String { card.id }
    }

    /// The cards that still lie there.
    private var stack: [ResultCard] {
        cards.filter { card in !thrown.contains { $0.id == card.id } }
    }

    /// Letting go beyond this decides.
    private static let threshold = 110.0

    /// What letting go here would do.
    private var intent: Decision? { Decision(swipe: drag, beyond: Self.threshold) }

    /// Where the drag is heading, and how close it is to deciding.
    private var hint: CardPose.Hint? {
        Decision(swipe: drag, beyond: 25).map { decision in
            let distance = decision == .seen ? abs(drag.height) : abs(drag.width)
            return .init(decision: decision, strength: min(1, (distance - 25) / (Self.threshold - 25)))
        }
    }

    /// How far the top card is gone. The others come forward with it.
    private var progress: Double { min(1, hypot(drag.width, drag.height) / 260) }

    var body: some View {
        VStack(spacing: 18) {
            deck
            buttons
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        // The system can end a touch without a word.
        .onChange(of: isHeld) { _, isHeld in
            if !isHeld, drag != .zero { withAnimation(Self.settle) { drag = .zero } }
        }
        .sheet(item: $detail) { TitleSheet(preview: $0) }
        .sensoryFeedback(.impact(weight: .light), trigger: intent) { _, new in new != nil }
        .sensoryFeedback(.impact(weight: .medium), trigger: throwCount)
        .task(id: stack.first?.id) {
            for card in stack.dropFirst().prefix(3) {
                if let url = card.posterUrl { _ = await ImageStore.shared.load(url) }
            }
        }
    }

    private var deck: some View {
        let stack = stack
        // Three to see, and one hidden behind them that is ready to move up.
        let lying = Array(stack.prefix(4))
        return ZStack {
            ForEach(thrown.map(\.card) + lying) { card in
                let flight = thrown.first { $0.id == card.id }
                let depth = lying.firstIndex(of: card) ?? 0
                TitleCard(card: card, showScore: showScore)
                    .modifier(pose(flight: flight, depth: depth))
                    .animation(flight.map { reduceMotion ? .easeOut(duration: 0.15) : $0.fling.animation } ?? Self.settle, value: flight?.id)
                    .animation(Self.settle, value: depth)
                    .zIndex(flight == nil ? -Double(depth) : 1)
                    .allowsHitTesting(flight == nil && depth == 0)
                    .accessibilityHidden(flight != nil || depth > 0)
                    .transition(.asymmetric(
                        insertion: reduceMotion ? .opacity : exits[card.id].map { .offset($0) } ?? .opacity,
                        removal: .identity
                    ))
            }
        }
        .animation(Self.settle, value: lying.map(\.id))
        .frame(maxWidth: 560, maxHeight: .infinity)
        .onGeometryChange(for: Double.self) { $0.size.height } action: { cardHeight = $0 }
        // Room for the edges of the cards below.
        .padding(.bottom, 22)
        .contentShape(.rect)
        .gesture(dragging)
        .onTapGesture { detail = stack.first.map { TitlePreview($0, showScore: showScore) } }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Shows details")
        .accessibilityActions {
            ForEach(Decision.allCases, id: \.self) { decision in
                Button(decision.label) { press(decision) }
            }
        }
    }

    private func pose(flight: Throw?, depth: Int) -> CardPose {
        if let flight {
            return CardPose(
                offset: reduceMotion ? .zero : flight.fling.end, turn: flight.turn, isFlat: reduceMotion,
                opacity: reduceMotion ? 0 : 1, hint: .init(decision: flight.decision, strength: 1)
            )
        }
        guard depth == 0 else { return CardPose(depth: min(2, Double(depth) - progress), isFlat: reduceMotion) }
        return CardPose(offset: drag, turn: drag.width / 20 * grip, isLifted: isHeld, isFlat: reduceMotion, hint: hint)
    }

    private var buttons: some View {
        GlassEffectContainer {
            HStack(alignment: .top, spacing: 18) {
                Button(action: takeBack) {
                    Image(systemName: "arrow.uturn.backward").font(.body.weight(.semibold)).frame(width: 34, height: 34)
                }
                .buttonStyle(.glass).buttonBorderShape(.circle)
                .disabled(!canUndo && thrown.isEmpty)
                .keyboardShortcut("z")
                .accessibilityLabel("Bring back the last card")
                .padding(.top, 8)

                ForEach(Decision.allCases, id: \.self) { decision in
                    VStack(spacing: 6) {
                        Button { press(decision) } label: {
                            Image(systemName: decision.symbol).font(.title2.bold())
                                .foregroundStyle(decision.color).frame(width: 48, height: 48)
                        }
                        .buttonStyle(.glass).buttonBorderShape(.circle)
                        .keyboardShortcut(decision.key, modifiers: [])
                        .accessibilityLabel(decision.label)
                        // The button that would do the same answers the drag.
                        .scaleEffect(intent == decision && !reduceMotion ? 1.18 : 1)
                        .animation(.spring(duration: 0.25, bounce: 0.5), value: intent)
                        Text(decision.label).font(.caption).foregroundStyle(.secondary).fixedSize()
                            .accessibilityHidden(true)
                    }
                    .frame(minWidth: 72)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var dragging: some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($isHeld) { _, isHeld, _ in isHeld = true }
            .onChanged { value in
                if drag == .zero { grip = value.startLocation.y < cardHeight * 0.6 ? 1 : -1 }
                drag = value.translation
                lastMove = value.time
            }
            .onEnded { value in
                // A finger that rested before letting go has no speed, whatever the gesture reports.
                let rested = value.time.timeIntervalSince(lastMove) > 0.1
                let velocity = rested ? .zero : value.velocity
                let target = rested ? value.translation : value.predictedEndTranslation
                // A quick flick counts as much as a long drag.
                if let decision = Decision(swipe: target, beyond: Self.threshold),
                   decision == Decision(swipe: value.translation, beyond: 20) {
                    throwCard(decision, Fling(from: value.translation, toward: target, speed: hypot(velocity.width, velocity.height)))
                } else {
                    // Back with the speed the finger had.
                    let square = max(1, drag.width * drag.width + drag.height * drag.height)
                    let speed = -(velocity.width * drag.width + velocity.height * drag.height) / square
                    withAnimation(.interpolatingSpring(duration: 0.42, bounce: 0.38, initialVelocity: max(-12, min(12, speed)))) { drag = .zero }
                }
            }
    }

    private func press(_ decision: Decision) {
        let direction = switch decision {
        case .like: CGSize(width: 1, height: -0.2)
        case .skip: CGSize(width: -1, height: -0.2)
        case .seen: CGSize(width: 0, height: -1)
        }
        grip = 1
        throwCard(decision, Fling(from: .zero, toward: direction, speed: 0))
    }

    private func throwCard(_ decision: Decision, _ fling: Fling) {
        guard let card = stack.first else { return }
        // In order, even if this card is faster than the one before.
        for flight in thrown { land(flight.id) }
        thrown.append(Throw(card: card, decision: decision, fling: fling, turn: max(-32, min(32, fling.end.width / 28)) * grip))
        exits[card.id] = fling.end
        drag = .zero
        throwCount += 1
        Task {
            // The last card and a match end the deck, so they fly first.
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.15 : fling.duration))
            land(card.id)
            // A room takes a moment to drop the card.
            try? await Task.sleep(for: .seconds(0.05))
            thrown.removeAll { $0.id == card.id && $0.isDecided }
        }
    }

    private func land(_ id: String) {
        guard let index = thrown.firstIndex(where: { $0.id == id }), !thrown[index].isDecided else { return }
        thrown[index].isDecided = true
        decide(thrown[index].card, thrown[index].decision)
    }

    private func takeBack() {
        // Still in the air: it never counted.
        if thrown.popLast()?.isDecided != false, canUndo { undo() }
    }
}

/// Where a thrown card goes: on in the direction of the finger, at its speed.
nonisolated struct Fling {
    let end: CGSize
    let duration: Double
    /// Speed at the start, compared to the average.
    private let start: Double

    /// Far enough to leave an iPad from its center.
    private static let distance = 1200.0

    init(from offset: CGSize, toward direction: CGSize, speed: Double) {
        let length = max(hypot(direction.width, direction.height), 0.001)
        end = CGSize(
            width: offset.width + direction.width / length * Self.distance,
            height: offset.height + direction.height / length * Self.distance
        )
        duration = min(0.38, max(0.22, Self.distance / max(speed, 1)))
        start = min(1, speed * duration / Self.distance)
    }

    var animation: Animation { .timingCurve(0.35, 0.35 * start, 0.75, 0.75, duration: duration) }
}

/// How a card lies, hangs on the finger or flies.
private struct CardPose: ViewModifier {
    var offset = CGSize.zero
    var turn = 0.0
    /// 0 on top, 1 and 2 below.
    var depth = 0.0
    var isLifted = false
    /// Without tilt and light, for Reduce Motion.
    var isFlat = false
    var opacity = 1.0
    var hint: Hint?
    @Environment(\.colorScheme) private var colorScheme

    struct Hint: Equatable {
        let decision: Decision
        /// 1 once letting go decides.
        let strength: Double
    }

    private let shape = RoundedRectangle(cornerRadius: 28)

    private func tilt(_ distance: CGFloat) -> Double { isFlat ? 0 : max(-12, min(12, distance / 14)) }

    func body(content: Content) -> some View {
        let sway = max(-1, min(1, offset.width / 200))
        content
            .overlay { shape.fill(hint?.decision.color ?? .clear).opacity(0.25 * (hint?.strength ?? 0)) }
            .overlay {
                // Light that slides over the card while it tilts.
                LinearGradient(colors: [.clear, .white.opacity(0.3), .clear], startPoint: .leading, endPoint: .trailing)
                    .scaleEffect(x: 0.8, y: 1.8)
                    .rotationEffect(.degrees(24))
                    .offset(x: sway * 220)
                    .opacity(isFlat ? 0 : abs(sway))
                    .clipShape(shape)
            }
            // On black, darker cards would vanish.
            .overlay { shape.fill(colorScheme == .dark ? .white.opacity(0.1 * max(0, depth)) : .black.opacity(0.22 * max(0, depth))) }
            // An edge, so black cards stay apart in the dark.
            .overlay { shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.4), .white.opacity(0.3)], startPoint: .top, endPoint: .bottom)) }
            .overlay { stamp }
            .background {
                shape.fill(.black).shadow(
                    color: .black.opacity(isLifted ? 0.45 : 0.28), radius: isLifted ? 26 : 12, y: isLifted ? 20 : 7
                )
            }
            .scaleEffect(isLifted && !isFlat ? 1.03 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.3), value: isLifted)
            .scaleEffect(1 - 0.055 * max(0, depth), anchor: .bottom)
            .rotation3DEffect(.degrees(tilt(offset.width)), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(-tilt(offset.height)), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            // Turn before moving. The other way round the path bends downwards.
            .rotationEffect(.degrees(isFlat ? 0 : turn))
            .offset(x: offset.width, y: offset.height + 13 * max(0, depth))
            .opacity(opacity)
    }

    private var stamp: some View {
        ZStack {
            if let hint {
                let decision = hint.decision
                Label(decision.label, systemImage: decision.symbol)
                    .font(.title.bold())
                    .foregroundStyle(decision.color)
                    .padding(.horizontal, 22).padding(.vertical, 14)
                    .background(.black.opacity(0.85), in: .rect(cornerRadius: 20))
                    .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(decision.color, lineWidth: 3) }
                    .rotationEffect(.degrees(isFlat ? 0 : decision == .like ? -10 : decision == .skip ? 10 : 0))
                    .scaleEffect(isFlat ? 1 : 0.6 + 0.4 * hint.strength + (hint.strength == 1 ? 0.08 : 0))
                    .animation(.spring(duration: 0.25, bounce: 0.5), value: hint.strength == 1)
                    .opacity(min(1, hint.strength * 1.6))
                    .transition(.opacity)
                    .id(decision)
            }
        }
        .animation(.easeOut(duration: 0.15), value: hint?.decision)
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityHidden(true)
    }
}

extension Decision {
    /// What a swipe over this distance means.
    nonisolated init?(swipe: CGSize, beyond distance: CGFloat) {
        if swipe.height < -distance, abs(swipe.height) > abs(swipe.width) {
            self = .seen
        } else if swipe.width > distance {
            self = .like
        } else if swipe.width < -distance {
            self = .skip
        } else {
            return nil
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .skip: "Not tonight"
        case .seen: "Seen it"
        case .like: "I’m in"
        }
    }

    var symbol: String {
        switch self {
        case .skip: "xmark"
        case .seen: "eye"
        case .like: "heart.fill"
        }
    }

    var color: Color {
        switch self {
        case .skip: .skip
        case .seen: .seen
        case .like: .like
        }
    }

    fileprivate var key: KeyEquivalent {
        switch self {
        case .skip: .leftArrow
        case .seen: .upArrow
        case .like: .rightArrow
        }
    }
}
