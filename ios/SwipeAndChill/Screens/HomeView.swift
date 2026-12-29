import SwiftUI

struct HomeView: View {
    @Environment(Library.self) private var library
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var posters: [URL] = []
    /// Where the title begins, as a share of the screen. The posters fade out there.
    @State private var titleTop = 0.45
    @State private var lastRoom = Identity.lastRoom
    @State private var isAskingName = false
    @State private var isCreating = false
    @State private var alert: String?

    private var name: String { library.data.name.isEmpty ? Identity.guestName : library.data.name }

    var body: some View {
        @Bindable var router = router
        GeometryReader { proxy in
            let bottom = proxy.safeAreaInsets.bottom + 16
            let screen = proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
            ScrollView {
                content
                    .frame(maxWidth: 460)
                    .onGeometryChange(for: Double.self) {
                        1 - ($0.size.height + bottom) / screen
                    } action: { titleTop = min(max($0, 0.2), 0.8) }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .bottom)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { background }
        .task(id: posters.isEmpty) {
            guard posters.isEmpty, let loaded = try? await API.shared.posters() else { return }
            withAnimation(.easeOut(duration: 0.9)) { posters = loaded }
        }
        .onChange(of: router.cover == nil) { lastRoom = Identity.lastRoom }
        .sheet(item: $router.joining) { JoinRoomView(code: $0.code, name: name, enter: enter) }
        .sheet(isPresented: $isAskingName) { NameView(done: create) }
        .errorAlert($alert)
    }

    private var background: some View {
        // Very large text needs the whole screen, so it gets a plain background.
        PosterWall(posters: typeSize.isAccessibilitySize ? [] : posters)
            .opacity(typeSize.isAccessibilitySize ? 0 : 1)
            .mask {
                LinearGradient(stops: [
                    // Dimmed behind the status bar too.
                    .init(color: .black.opacity(0.35), location: 0), .init(color: .black, location: 0.1),
                    .init(color: .black, location: titleTop * 0.55), .init(color: .clear, location: titleTop + 0.05)
                ], startPoint: .top, endPoint: .bottom)
            }
            .background(Color(.systemBackground))
            .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Swipe\(Text(verbatim: "&").foregroundStyle(.tint))Chill")
                .font(.system(size: 52, weight: .heavy)).kerning(-2)
                .lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityLabel(Text(verbatim: "Swipe&Chill"))
                .accessibilityAddTraits(.isHeader)
            Text("Find something everyone’s into tonight.")
                .font(.title3).foregroundStyle(.primary.opacity(0.75))
                .padding(.top, 4).padding(.bottom, 24)

            GlassEffectContainer(spacing: 10) {
                VStack(spacing: 10) {
                    Button("Play on this device") { router.cover = .game(surprise: false) }.primaryAction()
                    Button("Surprise us", systemImage: "dice") { router.cover = .game(surprise: true) }.secondaryAction()
                }
            }

            Text("Everyone on their own device").font(.headline).padding(.top, 28).padding(.bottom, 12)
            GlassEffectContainer(spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { roomButtons }
                    VStack(spacing: 10) { roomButtons }
                }
            }
            if let lastRoom {
                Button("Back to room \(lastRoom)", systemImage: "arrow.uturn.backward") { rejoin(lastRoom) }
                    .padding(.top, 16)
            }
        }
    }

    @ViewBuilder private var roomButtons: some View {
        Button("Create a room") {
            if name.isEmpty { isAskingName = true } else { create(name: name) }
        }
        .secondaryAction().disabled(isCreating)
        Button("Join") { router.joining = .init() }.secondaryAction()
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
