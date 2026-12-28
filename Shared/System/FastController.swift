import Foundation
import WidgetKit

/// Runs refreshes one after another, so that an older plan is never written over a newer one:
/// for instance salt pings added after a change to a dry mode had already cleared them.
private actor RefreshQueue {
    static let shared = RefreshQueue()
    private var last: Task<Void, Never>?

    func run(_ work: @escaping @Sendable () async -> Void) async {
        let previous = last
        let task = Task {
            await previous?.value
            await work()
        }
        last = task
        await task.value
    }
}

/// The one place a fast is started, ended or changed, for the app, widgets, controls, Siri,
/// Shortcuts and the watch. A fast of 24 hours or more is only ended by the
/// `...AfterConfirmation` calls, which need a hold-to-confirm or an intent confirmation first.
enum FastController {
    /// Posted after the stored state changed, so that an open app reads it again. A control or
    /// the Action button can end a fast while the app is on screen.
    static let didRefresh = Notification.Name("EmberFastDidRefresh")

    /// What "I ate" removed, kept in memory only so it can be undone.
    struct EndedFast: Equatable, Sendable {
        let manualStart: Date?
        let heavyCarbs: Bool
        let religiousEndedAt: Date?
        let elapsedHours: Double
    }

    enum EndOutcome: Equatable, Sendable {
        case ended(EndedFast)
        /// Nothing was changed.
        case needsConfirmation(elapsedHours: Double)
        case notFasting
    }

    enum StartOutcome: Equatable, Sendable {
        case started
        /// Nothing was changed: the new start would turn a long fast into a short one.
        case needsConfirmation(elapsedHours: Double)
    }

    @discardableResult
    static func start(at date: Date = .now) async -> StartOutcome {
        await start(at: date, confirmed: false)
    }

    /// Only after the user has confirmed that they mean to shorten a long fast.
    @discardableResult
    static func startAfterConfirmation(at date: Date) async -> StartOutcome {
        await start(at: date, confirmed: true)
    }

    private static func start(at date: Date, confirmed: Bool) async -> StartOutcome {
        let snapshot = EmberSnapshot.current()
        let newStart = min(date, .now)
        if !confirmed, let start = snapshot.manualStart,
           EndGuard.startChangeRequiresConfirmation(current: start, proposed: newStart, now: snapshot.now) {
            return .needsConfirmation(elapsedHours: snapshot.guardElapsedHours)
        }
        SharedStore.shared.startTime = newStart
        await refresh()
        return .started
    }

    /// "I ate". Refuses to end a fast of 24 hours or more.
    @discardableResult
    static func end() async -> EndOutcome {
        await end(confirmed: false)
    }

    /// Only after a hold-to-confirm or an intent confirmation.
    @discardableResult
    static func endAfterConfirmation() async -> EndOutcome {
        await end(confirmed: true)
    }

    private static func end(confirmed: Bool) async -> EndOutcome {
        let store = SharedStore.shared
        let snapshot = EmberSnapshot.current()
        guard snapshot.isFasting else { return .notFasting }
        if !confirmed && snapshot.requiresEndConfirmation {
            return .needsConfirmation(elapsedHours: snapshot.guardElapsedHours)
        }
        let ended = EndedFast(manualStart: store.startTime, heavyCarbs: store.lastMealHeavyCarbs,
                              religiousEndedAt: store.religiousEndedAt,
                              elapsedHours: snapshot.guardElapsedHours)
        store.startTime = nil
        store.lastMealHeavyCarbs = false
        if ReligiousMode(presetID: store.selectedMode) != nil { store.religiousEndedAt = snapshot.now }
        await refresh()
        #if os(iOS)
        // No food note while a dry window is still open.
        if ReminderPlan.needsRefeedNote(elapsedHours: ended.elapsedHours)
            && EmberSnapshot.current().allowsDrinkPrompts {
            await NotificationScheduler.sendRefeedNote()
        }
        #endif
        return .ended(ended)
    }

    /// Puts back a fast ended by mistake.
    static func undo(_ ended: EndedFast) async {
        let store = SharedStore.shared
        guard store.startTime == nil else { return }
        store.startTime = ended.manualStart
        store.lastMealHeavyCarbs = ended.heavyCarbs
        store.religiousEndedAt = ended.religiousEndedAt
        await refresh()
    }

    /// Re-derives notifications, the Live Activity and widgets from the stored state.
    static func refresh() async {
        await RefreshQueue.shared.run {
            // The watch has no reminders or Live Activity of its own: the iPhone's are mirrored
            // to it.
            #if os(iOS)
            let snapshot = EmberSnapshot.current()
            let unlocked = SharedStore.shared.isUnlocked
            await NotificationScheduler.reschedule(for: snapshot, unlocked: unlocked)
            await LiveActivityController.sync(snapshot, unlocked: unlocked)
            #endif
            WidgetCenter.shared.reloadAllTimelines()
            #if os(iOS)
            if #available(iOS 18.0, *) {
                ControlCenter.shared.reloadAllControls()
            }
            #endif
        }
        NotificationCenter.default.post(name: didRefresh, object: nil)
    }
}
