import AppIntents
import SwiftUI
import WidgetKit

/// Control Center, Lock Screen button and Action button.
@available(iOS 18.0, *)
struct EmberControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "EmberSwitch", provider: Provider()) { isOn in
            ControlWidgetToggle("Fasting", isOn: isOn, action: ToggleFastIntent()) { on in
                Label(on ? "ON" : "OFF", systemImage: on ? "flame.fill" : "flame")
            }
        }
        .displayName("Fasting Switch")
        .description("Start or end a fast.")
    }

    struct Provider: ControlValueProvider {
        var previewValue: Bool { false }

        func currentValue() async throws -> Bool { SharedStore.shared.startTime != nil }
    }
}
