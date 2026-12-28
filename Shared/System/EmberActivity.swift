import ActivityKit
import Foundation

struct EmberActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var phaseRaw: Int
        var nextChange: Date?
        /// A dry fast shows no stage name and no drink or salt wording.
        var isDry: Bool?

        var phase: FastingPhase { FastingPhase(rawValue: phaseRaw) ?? .fed }
    }

    var startTime: Date
    var greenScreen: Bool
}

enum LiveActivityController {
    /// Brings the Live Activity in line with the stored state.
    /// iOS ends an activity after 8 hours, so calling this on foreground also restarts it.
    static func sync(_ snapshot: EmberSnapshot, unlocked: Bool) async {
        let activities = Activity<EmberActivityAttributes>.activities
        guard let start = snapshot.start, let phase = snapshot.phase, unlocked, !snapshot.preset.isInfoOnly else {
            await end(activities)
            return
        }
        // A dry fast has no stages to announce: it goes stale when its window ends.
        let next = snapshot.isDry ? snapshot.religious?.current?.end
            : PhaseEngine.nextChange(start: start, now: snapshot.now, heavyCarbs: snapshot.heavyCarbs)?.date
        let state = EmberActivityAttributes.ContentState(phaseRaw: phase.rawValue, nextChange: next,
                                                         isDry: snapshot.isDry)
        let content = ActivityContent(state: state, staleDate: next)

        let current = activities.first {
            $0.activityState != .ended && $0.activityState != .dismissed
                && abs($0.attributes.startTime.timeIntervalSince(start)) < 1
                && $0.attributes.greenScreen == snapshot.settings.greenScreen
        }
        await end(activities.filter { $0.id != current?.id })

        if let current {
            await current.update(content)
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            let attributes = EmberActivityAttributes(startTime: start, greenScreen: snapshot.settings.greenScreen)
            // Fails harmlessly when the app may not start activities from the background.
            _ = try? Activity.request(attributes: attributes, content: content, pushType: nil)
        }
    }

    private static func end(_ activities: [Activity<EmberActivityAttributes>]) async {
        for activity in activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
