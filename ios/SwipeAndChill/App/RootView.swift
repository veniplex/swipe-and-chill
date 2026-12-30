import SwiftUI

struct RootView: View {
    /// Signing in during the welcome must not end it early.
    @State private var isWelcoming = false
    @Environment(Library.self) private var library
    @Environment(Router.self) private var router
    @AppStorage("isWelcomed") private var isWelcomed = false

    var body: some View {
        // Whoever used the app before this screen existed doesn't need it.
        if isWelcomed || library.data.ownerID != nil && !isWelcoming {
            tabs.onAppear { isWelcomed = true }
        } else {
            WelcomeView { withAnimation { isWelcomed = true } }.onAppear { isWelcoming = true }
        }
    }

    private var tabs: some View {
        @Bindable var router = router
        return TabView(selection: $router.tab) {
            Tab("Play", systemImage: "play.rectangle.on.rectangle", value: .play) { HomeView() }
            Tab("Matches", systemImage: "heart", value: .matches) { MatchesView() }
            Tab("Settings", systemImage: "gearshape", value: .settings) { SettingsView() }
        }
        .fullScreenCover(item: $router.cover) { cover in
            switch cover {
            case .game(let surprise): LocalGameView(game: LocalGame(surprise: surprise, library: library))
            case .room(let room, let name): RoomView(room: room, name: name)
            }
        }
    }
}
