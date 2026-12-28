import Foundation

extension SkyPhase {
    /// The sky to draw. A debug build can fix it with a launch argument.
    var forScreenshots: SkyPhase {
        #if DEBUG
        return Demo.sky ?? self
        #else
        return self
        #endif
    }
}

#if DEBUG

/// Launch arguments that set up a state for screenshots, such as
/// `-EmberDemo 9h -EmberDemoScreen settings -EmberDemoSky night`. Debug builds only.
///
/// `EmberDemo` replaces everything stored: eating, 2h, 9h, 15h, 21h, 30h, dry, ramadan, jewish
/// or onboarding. Without it, stored data is left alone.
enum Demo {
    static var state: String? { UserDefaults.standard.string(forKey: "EmberDemo") }

    /// A screen to open over home.
    static var screen: String? { UserDefaults.standard.string(forKey: "EmberDemoScreen") }

    /// Plays motion without taps, for recordings: `boot` keeps the first-run boot, `home` starts,
    /// advances and stops the timer by itself.
    static var motion: String? { UserDefaults.standard.string(forKey: "EmberDemoMotion") }

    /// Fixes the sky, so screenshots do not depend on the time of day.
    static var sky: SkyPhase? {
        UserDefaults.standard.string(forKey: "EmberDemoSky").flatMap(SkyPhase.init(rawValue:))
    }

    /// Call before anything reads the store.
    static func apply(now: Date = .now) {
        guard let state else { return }
        let group = SharedStore.appGroupID
        let defaults = UserDefaults(suiteName: group) ?? .standard
        defaults.removePersistentDomain(forName: group)
        let store = SharedStore.shared
        store.safetyAcknowledged = state != "onboarding"

        if state.hasSuffix("h"), let hours = Double(state.dropLast()) {
            // A few minutes more, so the time reads like a real one.
            store.startTime = now.addingTimeInterval(-(hours * 3600 + 14 * 60))
            return
        }
        switch state {
        case "dry":
            // A dry window that opened three hours ago and ends in five.
            let parts = Calendar.current.dateComponents([.hour, .minute], from: now)
            let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            var settings = ReligiousSettings()
            settings.custom = CustomWindow(start: .time((minute + 1440 - 194) % 1440),
                                           end: .time((minute + 290) % 1440), isDry: true)
            select(ReligiousMode.customWindowID, settings: settings, now: now)
        case "ramadan", "jewish":
            var settings = ReligiousSettings()
            settings.place = Cities.search("London").first
            select(state == "ramadan" ? ReligiousMode.ramadanID : ReligiousMode.jewishFastsID,
                   settings: settings, now: now)
        default:
            break
        }
    }

    private static func select(_ mode: String, settings: ReligiousSettings, now: Date) {
        let store = SharedStore.shared
        store.religious = settings
        store.selectedMode = mode
        store.religiousSince = now.addingTimeInterval(-86_400)
    }
}
#endif
