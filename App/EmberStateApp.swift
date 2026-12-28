import SwiftUI
import UserNotifications

@main
struct EmberStateApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var purchases = PurchaseManager()
    @StateObject private var model = EmberModel()
    @Environment(\.scenePhase) private var scenePhase

    #if DEBUG
    /// Before the model reads the store.
    init() {
        Demo.apply()
        if (Demo.state != nil || Demo.screen != nil) && Demo.motion != "boot" { BootGate.played = true }
    }
    #endif

    var body: some Scene {
        WindowGroup {
            MainView()
                .modifier(EmberRootOverlays())
                #if DEBUG
                .modifier(DemoScreens())
                #endif
                .environmentObject(model)
                .environmentObject(purchases)
                .tint(Theme.ember)
                .task {
                    EmberShortcuts.updateAppShortcutParameters()
                    await purchases.load()
                }
                // A change that arrived from the watch.
                .onReceive(NotificationCenter.default.publisher(for: WatchSync.didApply)
                    .receive(on: RunLoop.main)) { _ in model.reload() }
                // A change made by an intent while the app was on screen.
                .onReceive(NotificationCenter.default.publisher(for: FastController.didRefresh)
                    .receive(on: RunLoop.main)) { _ in model.reload() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.reload()
                Task { await FastController.refresh() }
            }
        }
    }
}

/// Lets reminders show while the app is open.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
