import SwiftUI

/// Observable mirror of SharedStore. Intents may change the store while the app is closed.
@MainActor
final class EmberModel: ObservableObject {
    private let store = SharedStore.shared

    /// The timer the user started. For what is running, read `snapshot(at:)`.
    @Published private(set) var startTime: Date?
    @Published private(set) var selectedMode = Presets.openID
    @Published private(set) var heavyCarbs = false
    @Published private(set) var settings = EmberSettings()
    @Published private(set) var religious = ReligiousSettings()
    @Published private(set) var religiousSince: Date?
    @Published private(set) var religiousEndedAt: Date?
    @Published private(set) var safetyAcknowledged = false
    /// Set when "I ate" was tapped on a fast of 24 hours or more: show a hold-to-confirm
    /// that calls `confirmEndFast()`.
    @Published var isConfirmingEnd = false
    /// Set while the break-fast screen covers the app.
    @Published var breakFastHours: Double?
    /// The fast just ended, for an "Undo".
    @Published private(set) var lastEnded: FastController.EndedFast?

    init() { reload() }

    func reload() {
        startTime = store.startTime
        selectedMode = store.selectedMode
        heavyCarbs = store.lastMealHeavyCarbs
        settings = store.settings
        religious = store.religious
        religiousSince = store.religiousSince
        religiousEndedAt = store.religiousEndedAt
        safetyAcknowledged = store.safetyAcknowledged
    }

    func snapshot(at date: Date) -> EmberSnapshot {
        EmberSnapshot.make(at: date, manualStart: startTime, heavyCarbs: heavyCarbs, mode: selectedMode,
                           settings: settings, religious: religious,
                           religiousSince: religiousSince, religiousEndedAt: religiousEndedAt)
    }

    /// The switch. `false` is "I ate"; on a long fast it only asks, by setting `isConfirmingEnd`.
    func setFasting(_ on: Bool) {
        let snapshot = snapshot(at: .now)
        guard on != snapshot.isFasting else { return }
        if on {
            startTime = .now
            lastEnded = nil
            Task {
                // Stored before anything is asked, so the start is not lost or moved while a
                // permission prompt is up.
                await FastController.start()
                reload()
                if await NotificationScheduler.requestAuthorization() {
                    await FastController.refresh()
                }
            }
        } else if snapshot.requiresEndConfirmation {
            isConfirmingEnd = true
        } else {
            showEnded()
            Task {
                let outcome = await FastController.end()
                record(outcome)
            }
        }
    }

    /// Only from a completed hold-to-confirm.
    func confirmEndFast() {
        isConfirmingEnd = false
        showEnded()
        Task {
            let outcome = await FastController.endAfterConfirmation()
            record(outcome)
        }
    }

    func undoEnd() {
        guard let ended = lastEnded else { return }
        lastEnded = nil
        Task {
            await FastController.undo(ended)
            reload()
        }
    }

    func forgetEnded() { lastEnded = nil }

    private func showEnded() {
        startTime = nil
        religiousEndedAt = .now
    }

    private func record(_ outcome: FastController.EndOutcome) {
        switch outcome {
        case .ended(let ended): lastEnded = ended
        case .needsConfirmation: isConfirmingEnd = true
        case .notFasting: break
        }
        reload()
    }

    /// "I actually ate at 8pm." Returns false, changing nothing, when this would shorten a long
    /// fast and `confirmed` is false.
    @discardableResult
    func backdate(to date: Date, confirmed: Bool = false) -> Bool {
        let date = min(date, .now)
        if !confirmed, let current = startTime,
           EndGuard.startChangeRequiresConfirmation(current: current, proposed: date, now: .now) {
            return false
        }
        startTime = date
        Task {
            if confirmed {
                await FastController.startAfterConfirmation(at: date)
            } else {
                await FastController.start(at: date)
            }
            reload()
        }
        return true
    }

    func select(_ preset: Preset) {
        store.selectedMode = preset.id
        reload()
        apply()
    }

    func updateReligious(_ change: (inout ReligiousSettings) -> Void) {
        var changed = religious
        change(&changed)
        store.religious = changed
        reload()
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
