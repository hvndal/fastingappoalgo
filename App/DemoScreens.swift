#if DEBUG
import SwiftUI

/// Opens the screen named by `-EmberDemoScreen`, for screenshots. Debug builds only.
struct DemoScreens: ViewModifier {
    @EnvironmentObject private var model: EmberModel
    @State private var shown: Screen?

    private struct Screen: Identifiable {
        let id: String
    }

    func body(content: Content) -> some View {
        content
            .sheet(item: $shown) { screen in view(screen.id) }
            .task { if Demo.motion == "home" { await playHome() } }
            .task {
                guard let name = Demo.screen else { return }
                try? await Task.sleep(for: .seconds(1))
                if name == "hold" {
                    model.isConfirmingEnd = true
                } else {
                    shown = Screen(id: name)
                }
            }
    }

    /// Starts, moves on a stage and stops the timer, as taps would. It starts by backdating to
    /// now, which unlike the switch never raises the notification prompt over the recording.
    private func playHome() async {
        func pause() async { try? await Task.sleep(for: .seconds(2.5)) }
        await pause()
        model.backdate(to: .now)
        await pause()
        model.backdate(to: .now.addingTimeInterval(-9.25 * 3600))
        await pause()
        model.setFasting(false)
        await pause()
        model.backdate(to: .now)
        await pause()
        model.setFasting(false)
    }

    @ViewBuilder
    private func view(_ name: String) -> some View {
        switch name {
        case "settings": SettingsView()
        case "styles": PresetsView()
        case "religious": ReligiousHomeView()
        case "rightnow": RightNowSheet()
        case "whentostop": WhenToStopView()
        case "backdate": BackdateView()
        case "safety": SafetyView()
        case "wallpaper": NavigationStack { WallpaperView() }
        case "unwell": ReligiousUnwellSheet()
        case "breakfast": BreakFastView(elapsedHours: 40) { shown = nil }
        default: EmptyView()
        }
    }
}
#endif
