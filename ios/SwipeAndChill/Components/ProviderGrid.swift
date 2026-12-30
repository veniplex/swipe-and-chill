import SwiftUI

/// Streaming services to pick from, as tiles.
struct ProviderGrid: View {
    @Environment(Library.self) private var library
    @State private var providers: [StreamingProvider] = ProviderGrid.known
    @State private var failed = false
    @State private var attempt = 0
    @ScaledMetric private var tileWidth = 150

    /// Kept between screens; the list hardly ever changes.
    private static var known: [StreamingProvider] = []

    var body: some View {
        Group {
            if failed {
                Button("Couldn’t load the streaming services. Try again.") { attempt += 1 }
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: tileWidth), spacing: 12)], spacing: 12) {
                    if providers.isEmpty {
                        ForEach(0..<8, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 24).fill(Color(.secondarySystemFill)).frame(height: 72).skeleton()
                        }
                    }
                    ForEach(providers) { tile($0) }
                }
            }
        }
        .task(id: attempt) {
            guard providers.isEmpty else { return }
            failed = false
            do {
                providers = try await API.shared.providers()
                Self.known = providers
            } catch {
                failed = !Task.isCancelled
            }
        }
        .sensoryFeedback(.selection, trigger: library.data.providers)
    }

    private func tile(_ provider: StreamingProvider) -> some View {
        let isOn = library.data.providers.contains(provider.id)
        return Button {
            withAnimation(.snappy) { library.setProvider(provider.id, selected: !isOn) }
        } label: {
            HStack(spacing: 12) {
                ProviderLogo(provider: provider, size: 44)
                    .overlay(alignment: .topTrailing) {
                        if isOn {
                            Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Color.brandFill).offset(x: 7, y: -7)
                        }
                    }
                Text(provider.name).font(.subheadline.weight(.semibold))
                    // A single word would be hyphenated.
                    .lineLimit(provider.name.contains(" ") ? 2 : 1).minimumScaleFactor(0.7)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 72)
            .background(isOn ? Color.brandFill.opacity(0.16) : Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
            .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(isOn ? Color.brandFill : .clear, lineWidth: 2) }
            .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

struct ProviderLogo: View {
    let provider: StreamingProvider
    var size: CGFloat = 30

    var body: some View {
        Group {
            if let logo = provider.logo {
                RemoteImage(url: logo)
            } else {
                Text(provider.name.prefix(1)).font(.headline)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.tertiarySystemFill))
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.23))
        .accessibilityHidden(true)
    }
}
