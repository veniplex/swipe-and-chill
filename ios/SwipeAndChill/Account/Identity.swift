import Foundation

/// Who this device is in a room, with or without an account.
enum Identity {
    private static let defaults = UserDefaults.standard
    /// One movie night.
    private static let roomLifetime: TimeInterval = 8 * 60 * 60

    static var token: String {
        if let token = defaults.string(forKey: "playerToken") { return token }
        let token = UUID().uuidString.lowercased()
        defaults.set(token, forKey: "playerToken")
        return token
    }

    static var guestName: String {
        get { defaults.string(forKey: "guestName") ?? "" }
        set { defaults.set(newValue, forKey: "guestName") }
    }

    /// The room to offer for rejoining.
    static var lastRoom: String? {
        get {
            guard let code = defaults.string(forKey: "lastRoom"),
                  let date = defaults.object(forKey: "lastRoomDate") as? Date,
                  Date.now.timeIntervalSince(date) < roomLifetime else { return nil }
            return code
        }
        set {
            defaults.set(newValue, forKey: "lastRoom")
            defaults.set(Date.now, forKey: "lastRoomDate")
        }
    }
}
