import SwiftUI

/// The first start: sign in or not, then the settings that matter for every round.
struct WelcomeView: View {
    private enum Step { case services, personal }

    let done: () -> Void
    @Environment(Account.self) private var account
    @Environment(Library.self) private var library
    @State private var path: [Step] = []
    @State private var name = Identity.guestName

    /// Signed in, and the account's data has arrived or failed to.
    private var isSignedIn: Bool { account.user != nil && !library.isLoadingAccount }

    var body: some View {
        NavigationStack(path: $path) {
            start.navigationDestination(for: Step.self) { step in
                switch step {
                case .services: services
                case .personal: personal
                }
            }
        }
        .onChange(of: isSignedIn) { _, signedIn in
            guard signedIn, path.isEmpty else { return }
            if !library.data.name.isEmpty { name = library.data.name }
            // Whoever comes back has picked their services before.
            path = library.data.providers.isEmpty ? [.services] : [.personal]
        }
    }

    private var start: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 40)
                    // Spacers would otherwise squeeze large text.
                    AppTitle().fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 40)
                    if Account.isAvailable {
                        Text("With an account, matches and settings follow you to every device.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                            .padding(.bottom, 18)
                        if account.user == nil {
                            SignInButtons()
                        } else {
                            ProgressView().controlSize(.large).padding(40)
                        }
                    }
                    Button("Continue without an account") { path = [.services] }
                        .font(.headline).frame(minHeight: 54)
                        .disabled(account.user != nil)
                }
                .padding(.horizontal, 24).padding(.bottom, 12)
                .readableWidth(420)
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { PosterBackdrop(veilsBottom: true) }
    }

    private var services: some View {
        page(step: 1, title: "Which services?", hint: "Only titles from these come up. Pick none to see everything.") {
            ProviderGrid()
        }
        .bottomAction { Button("Next") { path.append(.personal) }.primaryAction() }
    }

    private var personal: some View {
        page(step: 2, title: "Almost done", hint: "Everything can be changed later in the settings.") {
            section("Name in rooms") {
                NameField(name: $name)
                    .padding(.horizontal, 18).frame(minHeight: 54)
                    .background(Color(.secondarySystemGroupedBackground), in: .capsule)
            }
            section("Appearance") { ThemeCards() }
            section("Language") { LanguagePicker().pickerStyle(.segmented).labelsHidden() }
        }
        .scrollDismissesKeyboard(.interactively)
        .bottomAction { Button("Let’s go", action: finish).primaryAction() }
    }

    private func page(step: Int, title: LocalizedStringKey, hint: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepBar(step: step, count: 2)
                Text(hint).foregroundStyle(.secondary)
                content()
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
            .readableWidth(760)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button("Skip", action: finish) }
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func finish() {
        if !name.isBlank {
            if account.user == nil {
                Identity.guestName = name.trimmed
            } else if name.trimmed != library.data.name {
                library.setName(name.trimmed)
            }
        }
        done()
    }
}

/// Light, dark or like the device, each with a small picture of it.
private struct ThemeCards: View {
    @Environment(Display.self) private var display

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Display.Theme.allCases, id: \.self) { theme in
                let isOn = display.theme == theme
                Button { display.theme = theme } label: {
                    VStack(spacing: 10) {
                        preview(theme)
                            .clipShape(.rect(cornerRadius: 24))
                            .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(isOn ? Color.brandFill : Color(.separator), lineWidth: isOn ? 3 : 1) }
                        Text(theme.label).font(.subheadline.weight(.semibold)).foregroundStyle(isOn ? .primary : .secondary)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: display.theme)
    }

    private func preview(_ theme: Display.Theme) -> some View {
        HStack(spacing: 0) {
            if theme != .dark { Color(white: 0.95) }
            if theme != .light { Color(white: 0.06) }
        }
        .frame(height: 124)
        .overlay {
            VStack(spacing: 10) {
                Image(.logo).resizable().scaledToFit().frame(height: 50)
                Capsule().fill(Color.brandFill).frame(width: 50, height: 12)
            }
        }
        .accessibilityHidden(true)
    }
}

struct LanguagePicker: View {
    @Environment(Display.self) private var display

    var body: some View {
        @Bindable var display = display
        Picker(selection: $display.language) {
            Text("System").tag(String?.none)
            Text(verbatim: "Deutsch").tag(String?("de"))
            Text(verbatim: "English").tag(String?("en"))
        } label: {
            Label("Language", systemImage: "globe")
        }
    }
}
