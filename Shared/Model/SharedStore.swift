import Foundation

/// All persisted state lives in the App Group so the app, widgets and intents agree.
/// There is no history: only the current fast and the user's preferences.
struct EmberSettings: Codable, Equatable {
    var customHours = 18
    var phaseAlerts = true
    var electrolytes = true
    var electrolyteHours = ReminderOptions.defaultElectrolyteHours
    var greenScreen = false
    var sounds = false
    var buddy = true
}

struct SharedStore {
    static let shared = SharedStore()

    static var appGroupID: String {
        Bundle.main.object(forInfoDictionaryKey: "EmberAppGroup") as? String ?? "group.com.hvndal.emberstate"
    }

    private let defaults = UserDefaults(suiteName: SharedStore.appGroupID) ?? .standard

    private enum Key {
        static let startTime = "startTime"
        static let selectedMode = "selectedMode"
        static let heavyCarbs = "lastMealHeavyCarbs"
        static let settings = "settings"
        static let unlocked = "isUnlocked"
        static let safety = "safetyAcknowledged"
        static let religious = "religiousSettings"
        static let religiousSince = "religiousSince"
        static let religiousEndedAt = "religiousEndedAt"
    }

    /// The timer the user started. A window fast has no start stored: read EmberSnapshot
    /// for what is running, and change it only through FastController.
    var startTime: Date? {
        get { defaults.object(forKey: Key.startTime) as? Date }
        nonmutating set { defaults.set(newValue, forKey: Key.startTime) }
    }

    var selectedMode: String {
        get { defaults.string(forKey: Key.selectedMode) ?? Presets.openID }
        nonmutating set {
            guard newValue != selectedMode else { return }
            keepingOpenWindowFast {
                defaults.set(newValue, forKey: Key.selectedMode)
                if ReligiousMode(presetID: newValue) != nil {
                    religiousSince = .now
                    religiousEndedAt = nil
                }
            }
        }
    }

    var religious: ReligiousSettings {
        get {
            defaults.data(forKey: Key.religious)
                .flatMap { try? JSONDecoder().decode(ReligiousSettings.self, from: $0) } ?? ReligiousSettings()
        }
        nonmutating set {
            keepingOpenWindowFast { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.religious) }
        }
    }

    /// When the current religious mode was switched on.
    var religiousSince: Date? {
        get { defaults.object(forKey: Key.religiousSince) as? Date }
        nonmutating set { defaults.set(newValue, forKey: Key.religiousSince) }
    }

    /// The last "I ate", so the window it ended is not counted again. Not a history.
    var religiousEndedAt: Date? {
        get { defaults.object(forKey: Key.religiousEndedAt) as? Date }
        nonmutating set { defaults.set(newValue, forKey: Key.religiousEndedAt) }
    }

    /// A change of style, city or window must never end a running fast: if it removes the open
    /// window, or moves it to another fast, that fast carries on as an ordinary timer.
    private func keepingOpenWindowFast(_ change: () -> Void) {
        let before = EmberSnapshot.current(store: self).religious?.open
        change()
        let after = EmberSnapshot.current(store: self)
        guard let before,
              ReligiousSchedule.needsCarry(from: before, to: after.religious?.open, now: after.now)
        else { return }
        startTime = min(startTime ?? before.start, before.start)
    }

    var lastMealHeavyCarbs: Bool {
        get { defaults.bool(forKey: Key.heavyCarbs) }
        nonmutating set { defaults.set(newValue, forKey: Key.heavyCarbs) }
    }

    var settings: EmberSettings {
        get {
            defaults.data(forKey: Key.settings)
                .flatMap { try? JSONDecoder().decode(EmberSettings.self, from: $0) } ?? EmberSettings()
        }
        nonmutating set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.settings) }
    }

    /// Cache of the StoreKit entitlement, written only by PurchaseManager.
    var isUnlocked: Bool {
        get { defaults.bool(forKey: Key.unlocked) }
        nonmutating set { defaults.set(newValue, forKey: Key.unlocked) }
    }

    var safetyAcknowledged: Bool {
        get { defaults.bool(forKey: Key.safety) }
        nonmutating set { defaults.set(newValue, forKey: Key.safety) }
    }
}
