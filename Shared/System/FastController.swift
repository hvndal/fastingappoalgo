import Foundation
import WidgetKit

/// The one place a fast is started, ended or changed.
enum FastController {
    static func start(at date: Date = .now) async {
        SharedStore.shared.startTime = min(date, .now)
        await refresh()
    }

    static func end() async {
        let snapshot = EmberSnapshot.current()
        SharedStore.shared.startTime = nil
        SharedStore.shared.lastMealHeavyCarbs = false
        await refresh()
        if snapshot.isFasting && ReminderPlan.needsRefeedNote(elapsedHours: snapshot.elapsedHours) {
            await NotificationScheduler.sendRefeedNote()
        }
    }

    /// Re-derives notifications, the Live Activity and widgets from the stored state.
    static func refresh() async {
        let snapshot = EmberSnapshot.current()
        let unlocked = SharedStore.shared.isUnlocked
        await NotificationScheduler.reschedule(for: snapshot, unlocked: unlocked)
        await LiveActivityController.sync(snapshot, unlocked: unlocked)
        WidgetCenter.shared.reloadAllTimelines()
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadAllControls()
        }
    }
}
