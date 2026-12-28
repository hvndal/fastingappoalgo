import AppIntents
import SwiftUI
import WidgetKit

/// Control Center, Lock Screen button and Action button.
///
/// A control is drawn once and not again until something reloads it, so it shows clock times
/// ("Since 9:40 PM"), which stay true, and never a running count.
@available(iOS 18.0, *)
struct EmberControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "EmberSwitch", provider: Provider()) { state in
            ControlWidgetToggle(state.title, isOn: state.isOn, action: ToggleFastIntent()) { isOn in
                let label = state.label(showing: isOn)
                Label(label.text, systemImage: label.symbol)
            }
            .tint(Theme.ember)
        }
        .displayName("Ate / Not eating")
        .description("Start or end a fast. A fast of 24 hours or more is only ended in the app.")
    }

    struct ControlState {
        var isOn = false
        var title = String(localized: "Ate")
        var detail = String(localized: "Not fasting")
        var symbol = "zzz"
        var pendingOff = String(localized: "Ate")

        /// While a tap is being carried out, the system already shows the new position.
        func label(showing shown: Bool) -> (text: String, symbol: String) {
            if shown == isOn { return (detail, symbol) }
            return shown ? (String(localized: "Not eating"), "flame.fill") : (pendingOff, "zzz")
        }
    }

    struct Provider: ControlValueProvider {
        var previewValue: ControlState { ControlState() }

        func currentValue() async throws -> ControlState {
            guard SharedStore.shared.isUnlocked else {
                return ControlState(title: String(localized: "Unlock"), detail: String(localized: "Open EmberState"),
                                    symbol: "lock.fill", pendingOff: String(localized: "Open EmberState"))
            }
            return Self.state(for: EmberSurface(.current()))
        }

        private static func state(for surface: EmberSurface) -> ControlState {
            let snapshot = surface.snapshot
            let zone = EmberSurface.timeZone(for: snapshot)
            var state = ControlState()
            guard snapshot.isFasting, let start = snapshot.start else {
                if let next = surface.window?.start {
                    state.detail = String(localized: "Next fast \(EmberSurface.clock(next, in: zone)) · confirm locally")
                }
                return state
            }
            let since = String(localized: "Since \(EmberSurface.clock(start, in: zone))")
            state.isOn = true
            state.title = surface.mode == nil ? String(localized: "Not eating")
                : String(localized: "\(snapshot.preset.name) fast")
            state.symbol = snapshot.isDry ? "moon.stars.fill" : "flame.fill"
            state.detail = since
            switch surface.state {
            case .countdown:
                if let end = surface.window?.end {
                    let clock = EmberSurface.clock(end, in: zone)
                    switch surface.mode {
                    case .ramadan?: state.detail = String(localized: "Iftar \(clock) · confirm locally")
                    case .jewish?: state.detail = String(localized: "Nightfall \(clock) · confirm locally")
                    default: state.detail = String(localized: "Ends \(clock) · confirm locally")
                    }
                }
            case .windowOver:
                state.detail = String(localized: "Window ended · you can eat")
            case .warning:
                state.detail = String(localized: "Please eat · \(since)")
                state.symbol = "exclamationmark.triangle.fill"
            case .stage:
                let stage = EmberSurface.sentenceCase(surface.eyebrow)
                state.detail = String(localized: "\(since) · \(stage) (est.)")
                if snapshot.phase == .ketosis { state.symbol = "sparkle" }
            case .eating, .upcoming, .dry, .info:
                break
            }
            if snapshot.requiresEndConfirmation {
                state.pendingOff = String(localized: "Open the app to end")
            }
            return state
        }
    }
}
