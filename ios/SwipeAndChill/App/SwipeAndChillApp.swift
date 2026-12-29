import SwiftUI

@main
struct SwipeAndChillApp: App {
    @State private var library: Library
    @State private var account: Account
    @State private var router = Router()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let library = Library(remote: supabase.map(SupabaseLibrary.init))
        _library = State(initialValue: library)
        _account = State(initialValue: Account(library: library))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(account)
                .environment(router)
                .task { await account.observe() }
                .onOpenURL { router.open($0) }
                .onChange(of: scenePhase) { old, new in
                    // Something may have changed in the browser meanwhile.
                    guard new == .active, old != .active else { return }
                    Task {
                        await account.checkStillExists()
                        await library.refresh()
                    }
                }
        }
    }
}
