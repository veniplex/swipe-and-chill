import SwiftUI

/// Current posters over the whole screen, veiled so that text in the middle stays readable.
struct PosterBackdrop: View {
    /// Also veils the lower part, for screens with text down there.
    var veilsBottom = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var posters: [URL] = []
    @State private var language: String?

    var body: some View {
        // Very large text needs the whole screen, so it gets a plain background.
        PosterWall(posters: typeSize.isAccessibilitySize ? [] : posters)
            .overlay {
                LinearGradient(stops: [
                    veil(0.45, at: 0), veil(0.3, at: 0.14), veil(0.82, at: 0.32), veil(0.82, at: 0.68),
                    veil(veilsBottom ? 0.9 : 0.3, at: 0.86), veil(veilsBottom ? 0.9 : 0.45, at: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
            .background(Color(.systemBackground))
            .ignoresSafeArea()
            .task(id: locale) {
                let wanted = AppConfig.language
                guard language != wanted, let loaded = try? await API.shared.posters() else { return }
                language = wanted
                withAnimation(.easeOut(duration: 0.9)) { posters = loaded }
            }
    }

    private func veil(_ opacity: Double, at location: CGFloat) -> Gradient.Stop {
        .init(color: Color(.systemBackground).opacity(opacity), location: location)
    }
}

/// Logo, name and what the app is for.
struct AppTitle: View {
    var body: some View {
        VStack(spacing: 0) {
            Image(.logo).resizable().scaledToFit().frame(height: 112)
                .accessibilityHidden(true)
            Text("Swipe\(Text(verbatim: "&").foregroundStyle(.tint))Chill")
                .font(.system(size: 52, weight: .heavy)).kerning(-2)
                .lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityLabel(Text(verbatim: "Swipe&Chill"))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 16)
            Text("Movies and series for tonight.")
                .font(.callout).foregroundStyle(.primary.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.top, 8)
        }
    }
}
