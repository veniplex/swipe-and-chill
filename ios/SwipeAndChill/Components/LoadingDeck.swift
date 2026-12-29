import SwiftUI

/// A small deck being shuffled.
struct LoadingDeck: View {
    var text: LocalizedStringKey = "Shuffling your cards …"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 44) {
            if reduceMotion {
                ProgressView().controlSize(.large)
            } else {
                PhaseAnimator([0, 1, 2]) { phase in
                    ZStack {
                        ForEach(0..<3, id: \.self) { index in
                            let place = (index + phase) % 3
                            RoundedRectangle(cornerRadius: 18)
                                .fill(Color.brandFill.mix(with: Color(.systemBackground), by: Double(2 - place) * 0.3))
                                .frame(width: 110, height: 165)
                                .rotationEffect(.degrees(Double(place - 1) * 9))
                                .offset(x: CGFloat(place - 1) * 26)
                                .zIndex(Double(place))
                        }
                    }
                } animation: { _ in .spring(duration: 0.55, bounce: 0.25).delay(0.1) }
                .accessibilityHidden(true)
            }
            Text(text).font(.headline).multilineTextAlignment(.center)
        }
        .padding(24)
    }
}
