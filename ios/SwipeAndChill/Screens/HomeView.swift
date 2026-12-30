import SwiftUI

struct HomeView: View {
    @Environment(Library.self) private var library
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var posters: [URL] = []
    @State private var postersLanguage: String?
    @State private var lastRoom = Identity.lastRoom
    @State private var isStarting = false
    @State private var start: StartView.Choice?
    @State private var isAskingName = false
    @State private var isCreating = false
    @State private var alert: String?

    private var name: String { library.data.name.isEmpty ? Identity.guestName : library.data.name }

    var body: some View {
        @Bindable var router = router
        GeometryReader { proxy in
            ScrollView {
                content
                    .padding(24)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .overlay(alignment: .topTrailing) {
            Button("Settings", systemImage: "gearshape") { router.tab = .settings }
                .labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                .padding(.trailing, 16)
        }
        .background { background }
        .task(id: locale) {
            let language = AppConfig.language
            guard postersLanguage != language, let loaded = try? await API.shared.posters() else { return }
            postersLanguage = language
            withAnimation(.easeOut(duration: 0.9)) { posters = loaded }
        }
        .onChange(of: router.cover == nil) { lastRoom = Identity.lastRoom }
        // A room link must not be blocked by the open choice.
        .onChange(of: router.joining == nil) { isStarting = false }
        // Only one sheet at a time, so the choice waits until this one is gone.
        .sheet(isPresented: $isStarting, onDismiss: begin) { StartView(lastRoom: lastRoom, choice: $start) }
        .sheet(item: $router.joining) { JoinRoomView(code: $0.code, name: name, enter: enter) }
        .sheet(isPresented: $isAskingName) { NameView(done: create) }
        .errorAlert($alert)
    }

    private var background: some View {
        // Very large text needs the whole screen, so it gets a plain background.
        PosterWall(posters: typeSize.isAccessibilitySize ? [] : posters)
            .overlay {
                // Veils the posters behind the text, less above and below it.
                LinearGradient(stops: [
                    .init(color: Color(.systemBackground).opacity(0.45), location: 0),
                    .init(color: Color(.systemBackground).opacity(0.3), location: 0.14),
                    .init(color: Color(.systemBackground).opacity(0.82), location: 0.32),
                    .init(color: Color(.systemBackground).opacity(0.82), location: 0.68),
                    .init(color: Color(.systemBackground).opacity(0.3), location: 0.86),
                    .init(color: Color(.systemBackground).opacity(0.45), location: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
            .background(Color(.systemBackground))
            .ignoresSafeArea()
    }

    private var content: some View {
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
                .padding(.top, 8).padding(.bottom, 32)

            GlassEffectContainer(spacing: 10) {
                VStack(spacing: 10) {
                    Button { isStarting = true } label: { BusyLabel("Play", isBusy: isCreating) }.primaryAction().disabled(isCreating)
                    Button("Random round", systemImage: "dice") { router.cover = .game(surprise: true) }.secondaryAction()
                }
            }
            .frame(maxWidth: 280)
        }
    }

    private func begin() {
        defer { start = nil }
        switch start {
        case .thisDevice: router.cover = .game(surprise: false)
        case .create: if name.isEmpty { isAskingName = true } else { create(name: name) }
        case .join: router.joining = .init()
        case .rejoin(let code): rejoin(code)
        case nil: break
        }
    }

    private func create(name: String) {
        isCreating = true
        Task {
            do { enter(try await RoomClient.create(name: name), name: name) } catch { alert = ErrorText.message(for: error) }
            isCreating = false
        }
    }

    private func rejoin(_ code: String) {
        if name.isEmpty { router.joining = .init(code: code) } else { enter(RoomClient(code: code), name: name) }
    }

    private func enter(_ room: RoomClient, name: String) {
        if library.data.name.isEmpty { Identity.guestName = name }
        router.cover = .room(room, name: name)
    }
}

/// Asks whether to play on one device or in a room.
private struct StartView: View {
    enum Choice { case thisDevice, create, join, rejoin(String) }

    let lastRoom: String?
    @Binding var choice: Choice?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                row("On this device", detail: "Alone or together", symbol: "iphone", .thisDevice)
                row("Create a room", detail: "Everyone on their own device", symbol: "plus", .create)
                row("Join a room", detail: "With a code from friends", symbol: "person.2", .join)
                if let lastRoom {
                    Button("Back to room \(lastRoom)", systemImage: "arrow.uturn.backward") { choose(.rejoin(lastRoom)) }
                }
            }
            .navigationTitle("Choose how to play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        // Opaque, or the red button behind it makes the small text hard to read.
        .presentationBackground(Color(.systemGroupedBackground))
    }

    private func row(_ title: LocalizedStringKey, detail: LocalizedStringKey, symbol: String, _ choice: Choice) -> some View {
        Button { choose(choice) } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Color.primary)
                    Text(detail).font(.subheadline).foregroundStyle(Color.secondary)
                }
            } icon: {
                Image(systemName: symbol)
            }
        }
    }

    private func choose(_ choice: Choice) {
        self.choice = choice
        dismiss()
    }
}

/// Asks for the code and, the first time, a name.
private struct JoinRoomView: View {
    @State var code: String
    @State var name: String
    let enter: (RoomClient, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: Field?

    private enum Field { case code, name }

    private var isComplete: Bool { code.count == Catalog.codeLength && !name.isBlank }

    init(code: String, name: String, enter: @escaping (RoomClient, String) -> Void) {
        _code = State(initialValue: code)
        _name = State(initialValue: name)
        self.enter = enter
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Room code") {
                    TextField("Room code", text: $code)
                        .font(.system(.title, design: .monospaced, weight: .bold))
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .focused($focus, equals: .code)
                        .onChange(of: code) { _, new in code = RoomLink.clean(new) }
                }
                Section("Your name") {
                    NameField(name: $name).focused($focus, equals: .name)
                }
            }
            .onSubmit(join)
            .navigationTitle("Join a room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Join", action: join).disabled(!isComplete)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { focus = code.isEmpty ? .code : .name }
    }

    private func join() {
        guard isComplete else { return }
        dismiss()
        enter(RoomClient(code: code), name.trimmed)
    }
}

private struct NameView: View {
    let done: (String) -> Void
    @State private var name = ""
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            Form { NameField(name: $name).focused($isFocused) }
                .onSubmit(submit)
                .navigationTitle("What’s your name?")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Create", action: submit).disabled(name.isBlank)
                    }
                }
        }
        .presentationDetents([.medium])
        .onAppear { isFocused = true }
    }

    private func submit() {
        guard !name.isBlank else { return }
        dismiss()
        done(name.trimmed)
    }
}

struct NameField: View {
    @Binding var name: String

    var body: some View {
        TextField("Your name", text: $name)
            .textContentType(.nickname).autocorrectionDisabled().submitLabel(.done)
            .onChange(of: name) { _, new in name = String(new.prefix(Catalog.maxNameLength)) }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isBlank: Bool { trimmed.isEmpty }
}
