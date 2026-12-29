import SwiftUI

/// Slanted columns of current posters, drifting slowly. Pure decoration.
struct PosterWall: View {
    let posters: [URL]

    var body: some View {
        GeometryReader { proxy in
            let width = max(112, min(proxy.size.width / 3.2, 170))
            let columns = Int((proxy.size.width * 1.35 / width).rounded(.up))
            if !posters.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(0..<columns, id: \.self) { column in
                        PosterColumn(posters: slice(column, of: columns), width: width, movesDown: !column.isMultiple(of: 2), duration: 80 + Double(column) * 9)
                    }
                }
                .rotationEffect(.degrees(-9))
                .frame(width: proxy.size.width, height: proxy.size.height)
                .transition(.opacity)
            }
        }
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// Each column starts elsewhere in the list, so no title sits next to its twin.
    private func slice(_ column: Int, of columns: Int) -> [URL] {
        let count = min(6, posters.count)
        return (0..<count).map { posters[(column + $0 * columns) % posters.count] }
    }
}

private struct PosterColumn: View {
    let posters: [URL]
    let width: CGFloat
    let movesDown: Bool
    let duration: Double
    @State private var drifted = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let spacing: CGFloat = 12
    private var loop: CGFloat { CGFloat(posters.count) * (width * 1.5 + spacing) }

    var body: some View {
        VStack(spacing: spacing) {
            // Twice the same posters: after one loop the picture is identical.
            ForEach(0..<posters.count * 2, id: \.self) { index in
                RemoteImage(url: posters[index % posters.count])
                    .frame(width: width, height: width * 1.5)
                    .clipShape(.rect(cornerRadius: 14))
            }
        }
        // Without this, images arriving mid-drift are drawn where the drift ends.
        .geometryGroup()
        .offset(y: drifted == movesDown ? -loop / 2 : loop / 2)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) { drifted = true }
        }
    }
}
