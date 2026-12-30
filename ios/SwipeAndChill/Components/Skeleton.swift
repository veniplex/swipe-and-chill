import SwiftUI

extension View {
    /// Shows only the view's shape, softly pulsing, while its content loads.
    func skeleton(_ isLoading: Bool = true) -> some View {
        modifier(Skeleton(isLoading: isLoading))
    }
}

private struct Skeleton: ViewModifier {
    let isLoading: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if isLoading {
            content
                .redacted(reason: .placeholder)
                .phaseAnimator(reduceMotion ? [1] : [1, 0.45]) { view, opacity in
                    view.opacity(opacity)
                } animation: { _ in .easeInOut(duration: 0.8) }
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Loading")
        } else {
            content
        }
    }
}

/// A button's title with a spinner in front while its action runs.
struct BusyLabel: View {
    let title: LocalizedStringKey
    let isBusy: Bool

    init(_ title: LocalizedStringKey, isBusy: Bool) {
        self.title = title
        self.isBusy = isBusy
    }

    var body: some View {
        HStack(spacing: 8) {
            if isBusy { ProgressView().controlSize(.regular) }
            Text(title)
        }
    }
}
