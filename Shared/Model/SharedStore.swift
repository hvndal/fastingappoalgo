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
    }

    var startTime: Date? {
        get { defaults.object(forKey: Key.startTime) as? Date }
        nonmutating set { defaults.set(newValue, forKey: Key.startTime) }
    }

    var selectedMode: String {
        get { defaults.string(forKey: Key.selectedMode) ?? Presets.openID }
        nonmutating set { defaults.set(newValue, forKey: Key.selectedMode) }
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
