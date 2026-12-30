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

    @State private var offset = CGSize.zero
    @State private var leaving: Decision?
    @State private var detail: TitlePreview?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let threshold: CGFloat = 100

    /// What letting go here would do.
    private var intent: Decision? { leaving ?? decision(for: offset, beyond: 50) }

    /// How far the top card is gone. The next one comes forward with it.
    private var progress: Double { min(1, hypot(offset.width, offset.height) / 300) }

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                ForEach(cards.prefix(2).reversed()) { card in
                    let isTop = card.id == cards.first?.id
                    TitleCard(card: card, showScore: showScore)
                        .overlay { if isTop { stamp } }
                        .scaleEffect(isTop ? 1 : 0.95 + 0.05 * progress)
                        .opacity(isTop ? 1 : 0.6 + 0.4 * progress)
                        .offset(isTop ? offset : .zero)
                        .rotationEffect(.degrees(isTop ? offset.width / 22 : 0))
                        .allowsHitTesting(isTop)
                        .accessibilityHidden(!isTop)
                        .transition(.identity)
                }
            }
            .frame(maxWidth: 560, maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(drag)
            .onTapGesture { detail = cards.first.map { TitlePreview($0, showScore: showScore) } }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Shows details")
            .accessibilityActions {
                ForEach(Decision.allCases, id: \.self) { decision in
                    Button(decision.label) { leave(with: decision) }
                }
            }
            buttons
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .sheet(item: $detail) { TitleSheet(preview: $0) }
        .sensoryFeedback(.impact(weight: .light), trigger: intent) { _, new in new != nil }
        .task(id: cards.first?.id) {
            for card in cards.dropFirst().prefix(3) {
                if let url = card.posterUrl { _ = await ImageStore.shared.load(url) }
            }
        }
    }

    @ViewBuilder private var stamp: some View {
        if let intent {
            Text(intent.label)
                .font(.title2.bold())
                .foregroundStyle(intent.color)
                .padding(.horizontal, 20).padding(.vertical, 12)
                .background(.black.opacity(0.8), in: .rect(cornerRadius: 18))
                .environment(\.colorScheme, .dark)
                .accessibilityHidden(true)
        }
    }

    private var buttons: some View {
        GlassEffectContainer {
            HStack(alignment: .top, spacing: 18) {
                Button(action: undo) {
                    Image(systemName: "arrow.uturn.backward").font(.body.weight(.semibold)).frame(width: 34, height: 34)
                }
                .buttonStyle(.glass).buttonBorderShape(.circle)
                .disabled(!canUndo || leaving != nil)
                .keyboardShortcut("z")
                .accessibilityLabel("Bring back the last card")
                .padding(.top, 8)

                ForEach(Decision.allCases, id: \.self) { decision in
                    VStack(spacing: 6) {
                        Button { leave(with: decision) } label: {
                            Image(systemName: decision.symbol).font(.title2.bold())
                                .foregroundStyle(decision.color).frame(width: 48, height: 48)
                        }
                        .buttonStyle(.glass).buttonBorderShape(.circle)
                        .keyboardShortcut(decision.key, modifiers: [])
                        .accessibilityLabel(decision.label)
                        Text(decision.label).font(.caption).foregroundStyle(.secondary).fixedSize()
                            .accessibilityHidden(true)
                    }
                    .frame(minWidth: 72)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if leaving == nil { offset = value.translation }
            }
            .onEnded { value in
                guard leaving == nil else { return }
                // A quick flick counts as much as a long drag.
                if let decision = decision(for: value.predictedEndTranslation, beyond: threshold * 1.4),
                   decision == self.decision(for: value.translation, beyond: 20) {
                    leave(with: decision)
                } else {
                    withAnimation(.spring(duration: 0.35, bounce: 0.3)) { offset = .zero }
                }
            }
    }

    private func decision(for offset: CGSize, beyond distance: CGFloat) -> Decision? {
        if offset.height < -distance, abs(offset.height) > abs(offset.width) { return .seen }
        if offset.width > distance { return .like }
        if offset.width < -distance { return .skip }
        return nil
    }

    private func leave(with decision: Decision) {
        guard leaving == nil, let card = cards.first else { return }
        leaving = decision
        withAnimation(.easeIn(duration: reduceMotion ? 0 : 0.24)) {
            if !reduceMotion {
                switch decision {
                case .seen: offset.height = -1200
                case .like: offset.width = 1000
                case .skip: offset.width = -1000
                }
            }
        } completion: {
            decide(card, decision)
            offset = .zero
            leaving = nil
        }
    }
}

extension Decision {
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
