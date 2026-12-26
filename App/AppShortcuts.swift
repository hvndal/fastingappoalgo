import AppIntents

struct EmberShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartFastIntent(),
                    phrases: ["Start fasting with \(.applicationName)",
                              "I'm done eating \(.applicationName)"],
                    shortTitle: "Start Fast", systemImageName: "flame")
        AppShortcut(intent: EndFastIntent(),
                    phrases: ["End fast with \(.applicationName)", "I ate \(.applicationName)"],
                    shortTitle: "End Fast", systemImageName: "fork.knife")
        AppShortcut(intent: CheckModeIntent(),
                    phrases: ["What mode am I in with \(.applicationName)",
                              "Check \(.applicationName)"],
                    shortTitle: "Check Mode", systemImageName: "gauge.medium")
    }
}
