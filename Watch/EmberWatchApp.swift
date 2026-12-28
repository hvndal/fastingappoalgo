import SwiftUI
import WatchKit

@main
struct EmberWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchDelegate.self) private var delegate
    @StateObject private var model = WatchModel()
    @Environment(\.scenePhase) private var scenePhase

    #if DEBUG
    /// Before the model reads the store.
    init() { Demo.apply() }
    #endif

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(model)
                .tint(Theme.ember)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.reload() }
        }
    }
}

final class WatchDelegate: NSObject, WKApplicationDelegate {
    func applicationDidFinishLaunching() {
        MainActor.assumeIsolated { WatchSync.shared.activate() }
    }
}
