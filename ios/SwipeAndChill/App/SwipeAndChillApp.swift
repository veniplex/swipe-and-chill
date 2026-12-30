import Network
import SwiftUI

@main
struct SwipeAndChillApp: App {
    @State private var library: Library
    @State private var account: Account
    @State private var router = Router()
    @State private var display = Display()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let library = Library(remote: Backend.isConfigured ? FirestoreLibrary() : nil)
        _library = State(initialValue: library)
        _account = State(initialValue: Account(library: library))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(account)
                .environment(router)
                .environment(display)
                .environment(\.locale, display.locale)
                .preferredColorScheme(display.theme.colorScheme)
                .task { await account.observe() }
                .task {
                    // Back online: catch up on what didn't reach the account.
                    for await path in NWPathMonitor() where path.status == .satisfied && library.syncFailed {
                        await library.refresh()
                    }
                }
                .onOpenURL { url in
                    if !Account.handle(url) { router.open(url) }
                }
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
