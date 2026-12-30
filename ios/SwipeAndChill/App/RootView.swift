import SwiftUI

struct RootView: View {
    @Environment(Library.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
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
