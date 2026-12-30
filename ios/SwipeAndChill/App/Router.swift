import Foundation
import Observation

/// Where the app is, and what opened links ask for.
@Observable
final class Router {
    enum Tab: Hashable { case play, matches, settings }

    enum Cover: Identifiable {
        case game(surprise: Bool)
        case room(RoomClient, name: String)

        var id: String {
            switch self {
            case .game(let surprise): "game-\(surprise)"
            case .room(let room, _): "room-\(room.code)"
            }
        }
    }

    var tab = Tab.play
    var cover: Cover? {
        didSet {
            // Leaving belongs to closing the cover. The view also disappears when something covers it.
            if case .room(let room, _) = oldValue, cover?.id != oldValue?.id { room.leave() }
        }
    }
    /// The sheet for joining a room, with the code from a link if there was one.
    var joining: JoinRequest?

    struct JoinRequest: Identifiable {
        var code = ""
        var id: String { code }
    }

    func open(_ url: URL) {
        guard let code = RoomLink.code(in: url) else { return }
        if case .room(let room, _) = cover, room.code == code { return }
        cover = nil
        tab = .play
        joining = JoinRequest(code: code)
    }
}

nonisolated enum RoomLink {
    /// Accepts `swipeandchill://room/CODE` and `https://…/room/CODE`.
    static func code(in url: URL) -> String? {
        var parts = url.pathComponents.filter { $0 != "/" }
        if url.scheme == "swipeandchill", let host = url.host() { parts.insert(host, at: 0) }
        guard parts.count == 2, parts[0] == "room" else { return nil }
        let code = clean(parts[1])
        return code.count == Catalog.codeLength ? code : nil
    }

    static func clean(_ input: String) -> String {
        String(input.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(Catalog.codeLength))
    }

    /// Opens in the browser, so friends can join without the app.
    static func url(for code: String) -> URL {
        AppConfig.apiBaseURL.appending(path: "room/\(code)")
    }
}
