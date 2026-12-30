import SwiftUI

/// Streaming services as a multiple-choice list, for use inside a List or Form.
struct ProviderRows: View {
    @Environment(Library.self) private var library
    @State private var providers: [StreamingProvider] = ProviderRows.known
    @State private var failed = false
    @State private var attempt = 0

    /// Kept between screens; the list hardly ever changes.
    private static var known: [StreamingProvider] = []

    var body: some View {
        Group {
            if failed {
                Button("Couldn’t load the streaming services. Try again.") { attempt += 1 }
            } else if providers.isEmpty {
                ForEach(0..<5, id: \.self) { row in
                    Label {
                        Text(verbatim: String(repeating: "x", count: 8 + row * 5 % 7))
                    } icon: {
                        RoundedRectangle(cornerRadius: 7).fill(Color(.tertiarySystemFill)).frame(width: 30, height: 30)
                    }
                    .skeleton()
                }
            }
            ForEach(providers) { provider in
                Toggle(isOn: Binding {
                    library.data.providers.contains(provider.id)
                } set: {
                    library.setProvider(provider.id, selected: $0)
                }) {
                    Label {
                        Text(provider.name)
                    } icon: {
                        ProviderLogo(provider: provider)
                    }
                }
                .toggleStyle(CheckmarkToggleStyle())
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
}

struct ProviderLogo: View {
    let provider: StreamingProvider
    @ScaledMetric private var size = 30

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

/// The checkmark lists use for multiple selection.
struct CheckmarkToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack {
                configuration.label
                Spacer()
                Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(.tint)
                    .opacity(configuration.isOn ? 1 : 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}
