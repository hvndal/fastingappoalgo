import ActivityKit
import Foundation

struct EmberActivityAttributes: ActivityAttributes {
    /// What "I ate" does on the activity.
    enum EndAction: String, Codable, Hashable {
        /// One tap ends the fast, through the shared guard.
        case button
        /// A long fast: the tap only opens the app, where it takes a hold to end.
        case openApp
        /// Inside a dry window, or before one, there is no food action.
        case none
    }

    struct ContentState: Codable, Hashable {
        var phaseRaw: Int
        /// When what is shown goes out of date.
        var nextChange: Date?
        /// A dry fast shows no stage name and no drink or salt wording.
        var isDry: Bool?
        /// Pixel art rows, already blended toward the next stage.
        var art: [String]?
        var eyebrow: String?
        var line: String?
        var note: String?
        var tint: SurfaceTint?
        /// Set for a countdown: the clock runs from `from` down to `until`.
        var from: Date?
        var until: Date?
        /// A meter that fills by itself between two dates, or a fixed one.
        var meterFrom: Date?
        var meterTo: Date?
        var meter: Double?
        /// Set whenever a computed religious time is on show.
        var confirm: String?
        var endAction: EndAction?
        /// The activity goes stale because a new stage begins.
        var nextIsStage: Bool?

        var phase: FastingPhase { FastingPhase(rawValue: phaseRaw) ?? .fed }
    }

    var startTime: Date
    var greenScreen: Bool
}

enum LiveActivityController {
    /// A window that begins this soon gets an activity counting down to it.
    private static let leadTime: TimeInterval = 2 * 3600

    /// Brings the Live Activity in line with the stored state.
    /// iOS ends an activity after 8 hours, so calling this on foreground also restarts it.
    static func sync(_ snapshot: EmberSnapshot, unlocked: Bool) async {
        let activities = Activity<EmberActivityAttributes>.activities
        guard unlocked, !snapshot.preset.isInfoOnly, let plan = plan(for: snapshot) else {
            await end(activities)
            return
        }
        let content = ActivityContent(state: plan.state, staleDate: plan.state.nextChange)

        let current = activities.first {
            $0.activityState != .ended && $0.activityState != .dismissed
                && abs($0.attributes.startTime.timeIntervalSince(plan.start)) < 1
                && $0.attributes.greenScreen == snapshot.settings.greenScreen
        }
        await end(activities.filter { $0.id != current?.id })

        if let current {
            await current.update(content)
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            let attributes = EmberActivityAttributes(startTime: plan.start,
                                                     greenScreen: snapshot.settings.greenScreen)
            // Fails harmlessly when the app may not start activities from the background.
            _ = try? Activity.request(attributes: attributes, content: content, pushType: nil)
        }
    }

    /// The start the activity belongs to and what it shows, or nil for no activity.
    static func plan(for snapshot: EmberSnapshot)
        -> (start: Date, state: EmberActivityAttributes.ContentState)? {
        let surface = EmberSurface(snapshot)
        let now = snapshot.now
        let start: Date
        if let running = snapshot.start {
            start = running
        } else if surface.state == .upcoming, let next = surface.window?.start,
                  next.timeIntervalSince(now) <= leadTime {
            start = next
        } else {
            return nil
        }

        var state = EmberActivityAttributes.ContentState(phaseRaw: snapshot.phase?.rawValue ?? 0)
        state.isDry = snapshot.isDry
        state.art = surface.art
        state.eyebrow = surface.eyebrow
        state.line = surface.line
        state.note = surface.note
        state.tint = surface.tint
        state.meter = surface.meter
        state.confirm = surface.confirm

        if let until = surface.until {
            state.until = until
            state.from = surface.state == .countdown ? min(surface.window?.start ?? now, now) : now
            if surface.meter != nil, let window = surface.window {
                state.meterFrom = window.start
                state.meterTo = window.end
            }
        } else if surface.state == .stage, let phase = snapshot.phase,
                  surface.meter != nil, phase < .ketosis,
                  !EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours),
                  let next = FastingPhase(rawValue: phase.rawValue + 1) {
            state.meterFrom = PhaseEngine.date(of: phase, start: start, heavyCarbs: snapshot.heavyCarbs)
            state.meterTo = PhaseEngine.date(of: next, start: start, heavyCarbs: snapshot.heavyCarbs)
        }

        // A style's target under 24 hours is marked as reached; longer ones never are.
        if surface.state == .stage, let target = snapshot.targetHours,
           !EndGuard.requiresConfirmation(elapsedHours: Double(target)),
           !EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours),
           snapshot.elapsedHours >= Double(target) {
            let name = snapshot.preset.id == Presets.customID ? String(localized: "\(target)h") : snapshot.preset.name
            state.eyebrow = String(localized: "\(name) REACHED")
            state.line = String(localized: "Your window is complete")
            state.note = String(localized: "Eat when ready")
            state.meter = 1
            state.meterFrom = nil
            state.meterTo = nil
        }

        if surface.state == .upcoming || (snapshot.isDry && surface.state == .countdown) {
            state.endAction = EmberActivityAttributes.EndAction.none
        } else if snapshot.requiresEndConfirmation {
            state.endAction = .openApp
        } else {
            state.endAction = .button
        }

        // Nothing here can redraw itself, so it goes stale at the first thing that would change it.
        var changes: [Date] = []
        var stageChange: Date?
        if let until = surface.until {
            changes.append(until)
        } else if !snapshot.isDry,
                  let next = PhaseEngine.nextChange(start: start, now: now, heavyCarbs: snapshot.heavyCarbs) {
            stageChange = next.date
            changes.append(next.date)
        }
        if snapshot.isFasting {
            // From 24 hours the button must stop ending the fast by itself.
            let oldest = now.addingTimeInterval(-snapshot.guardElapsedHours * 3600)
            changes.append(oldest.addingTimeInterval(EndGuard.confirmationHours * 3600))
            let stopHour = snapshot.isDry ? ReminderPlan.dryStopHour : ReminderPlan.stopHour
            changes.append(start.addingTimeInterval(stopHour * 3600))
        }
        state.nextChange = changes.filter { $0 > now }.min()
        state.nextIsStage = state.nextChange != nil && state.nextChange == stageChange
        return (start, state)
    }

    private static func end(_ activities: [Activity<EmberActivityAttributes>]) async {
        for activity in activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
