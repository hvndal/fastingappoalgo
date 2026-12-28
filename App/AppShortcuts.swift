import AppIntents

struct EmberShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartFastIntent(),
                    phrases: ["I'm done eating with \(.applicationName)",
                              "I'm done eating \(.applicationName)",
                              "Start fasting with \(.applicationName)",
                              "Start fasting with \(.applicationName), I stopped \(\.$stopped)",
                              "I stopped eating \(\.$stopped) with \(.applicationName)"],
                    shortTitle: "I'm done eating", systemImageName: "flame")
        AppShortcut(intent: EndFastIntent(),
                    phrases: ["I ate \(.applicationName)",
                              "I ate with \(.applicationName)",
                              "End fast with \(.applicationName)"],
                    shortTitle: "I ate", systemImageName: "fork.knife")
        AppShortcut(intent: CheckModeIntent(),
                    phrases: ["What mode am I in with \(.applicationName)",
                              "What mode am I in in \(.applicationName)",
                              "Check \(.applicationName)"],
                    shortTitle: "What mode am I in", systemImageName: "gauge.medium")
        AppShortcut(intent: TimeUntilFastEndsIntent(),
                    phrases: ["Time until iftar in \(.applicationName)",
                              "Time until my fast ends in \(.applicationName)",
                              "When does my fast end with \(.applicationName)",
                              "How long until nightfall with \(.applicationName)"],
                    shortTitle: "Time left", systemImageName: "sunset")
        AppShortcut(intent: TimelineWallpaperIntent(),
                    phrases: ["Get my \(.applicationName) timeline wallpaper",
                              "Timeline wallpaper from \(.applicationName)"],
                    shortTitle: "Timeline wallpaper", systemImageName: "photo")
    }

    static var shortcutTileColor: ShortcutTileColor = .orange
}
