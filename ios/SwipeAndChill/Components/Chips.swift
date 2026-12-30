import SwiftUI

/// Puts views next to each other and wraps like text.
struct FlowLayout: Layout {
    var spacing: CGFloat = 9

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, in: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, arrange(subviews, in: bounds.width).frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, in width: CGFloat) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var origin = CGPoint.zero
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if origin.x > 0, origin.x + size.width > width {
                origin = CGPoint(x: 0, y: origin.y + lineHeight + spacing)
                lineHeight = 0
            }
            frames.append(CGRect(origin: origin, size: size))
            origin.x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return (frames, CGSize(width: frames.map(\.maxX).max() ?? 0, height: origin.y + lineHeight))
    }
}

/// An option to switch on and off, as a pill.
struct ChipToggleStyle: ToggleStyle {
    var symbol = "checkmark"
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.snappy) { configuration.isOn.toggle() }
        } label: {
            HStack(spacing: 7) {
                if configuration.isOn { Image(systemName: symbol).font(.footnote.bold()) }
                configuration.label
            }
            .font(.callout.weight(.semibold))
            .foregroundStyle(configuration.isOn ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .padding(.horizontal, 17)
            .frame(minHeight: 46)
            .background(configuration.isOn ? Color.brandFill : Color(.secondarySystemBackground), in: .capsule)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

/// A big card for one of a few choices. It tilts when chosen.
struct ChoiceCard<Content: View>: View {
    let isSelected: Bool
    var fill = Color.brandFill
    var tilt = -2.0
    let action: () -> Void
    @ViewBuilder let content: Content
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.45), action)
        } label: {
            content
                .background(isSelected ? fill : Color(.secondarySystemBackground), in: .rect(cornerRadius: 26))
                .contentShape(.rect(cornerRadius: 26))
                .rotationEffect(.degrees(isSelected ? tilt : 0))
                .opacity(isEnabled ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
