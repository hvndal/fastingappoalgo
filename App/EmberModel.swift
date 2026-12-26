import SwiftUI

/// Observable mirror of SharedStore. Intents may change the store while the app is closed.
@MainActor
final class EmberModel: ObservableObject {
    private let store = SharedStore.shared

    @Published private(set) var startTime: Date?
    @Published private(set) var selectedMode = Presets.openID
    @Published private(set) var heavyCarbs = false
    @Published private(set) var settings = EmberSettings()
    @Published private(set) var safetyAcknowledged = false

    init() { reload() }

    func reload() {
        startTime = store.startTime
        selectedMode = store.selectedMode
        heavyCarbs = store.lastMealHeavyCarbs
        settings = store.settings
        safetyAcknowledged = store.safetyAcknowledged
    }

    func snapshot(at date: Date) -> EmberSnapshot {
        EmberSnapshot(start: startTime, now: date, heavyCarbs: heavyCarbs,
                      preset: Presets.preset(id: selectedMode),
                      targetHours: Presets.targetHours(id: selectedMode, customHours: settings.customHours),
                      settings: settings)
    }

    func setFasting(_ on: Bool) {
        startTime = on ? .now : nil
        Task {
            if on {
                _ = await NotificationScheduler.requestAuthorization()
                await FastController.start()
            } else {
                await FastController.end()
            }
            reload()
        }
    }

    /// "I actually ate at 8pm."
    func backdate(to date: Date) {
        startTime = min(date, .now)
        Task {
            await FastController.start(at: date)
            reload()
        }
    }

    func select(_ preset: Preset) {
        selectedMode = preset.id
        store.selectedMode = preset.id
        apply()
    }

    func setHeavyCarbs(_ value: Bool) {
        heavyCarbs = value
        store.lastMealHeavyCarbs = value
        apply()
    }

    func update(_ change: (inout EmberSettings) -> Void) {
        change(&settings)
        store.settings = settings
        apply()
    }

    func acknowledgeSafety() {
        safetyAcknowledged = true
        store.safetyAcknowledged = true
    }

    private func apply() {
        Task { await FastController.refresh() }
    }
}
