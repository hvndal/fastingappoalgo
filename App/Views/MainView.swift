import SwiftUI

struct MainView: View {
    @EnvironmentObject private var model: EmberModel
    @State private var sheet: Sheet?

    enum Sheet: String, Identifiable {
        case settings, presets, backdate
        var id: String { rawValue }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            content(model.snapshot(at: timeline.date))
        }
        .background(Theme.paper.ignoresSafeArea())
        .sheet(item: $sheet) { item in
            switch item {
            case .settings: SettingsView()
            case .presets: PresetsView()
            case .backdate: BackdateView()
            }
        }
        .sheet(isPresented: $model.isConfirmingEnd) { endLongFast }
        .fullScreenCover(isPresented: Binding(get: { !model.safetyAcknowledged }, set: { _ in })) {
            SafetyView(isOnboarding: true)
        }
    }

    private var endLongFast: some View {
        let snapshot = model.snapshot(at: .now)
        return VStack(spacing: 12) {
            Text(EmberText.endLongTitle).font(.emberDisplay(30))
            Text(EmberText.endLongBody(hours: Int(snapshot.guardElapsedHours), isDry: snapshot.isDry))
                .font(.emberText(16))
            HoldToConfirmButton(title: String(localized: "HOLD TO END · I ATE"),
                                accessibilityTitle: String(localized: "End fast, I ate")) {
                model.confirmEndFast()
            }
            Text("Press and hold. Letting go early cancels.")
                .font(.emberText(12))
                .foregroundStyle(Theme.muted)
            Button("Go back") { model.isConfirmingEnd = false }
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .multilineTextAlignment(.center)
        .padding(20)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func content(_ snapshot: EmberSnapshot) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                screen(snapshot)
                VStack(spacing: 6) {
                    if let start = snapshot.start {
                        Text(start, style: .timer)
                            .font(.system(size: 56, weight: .light).monospacedDigit())
                            .multilineTextAlignment(.center)
                    } else {
                        Text(verbatim: "0:00").font(.system(size: 56, weight: .light).monospacedDigit())
                            .foregroundStyle(Theme.muted)
                    }
                    Text(snapshot.title).font(.pixelLabel(.title3))
                    Text(snapshot.subtitle)
                        .font(.system(.body, design: .serif))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                }
                if let warning = snapshot.warning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.red)
                }
                if let progress = snapshot.progress {
                    PixelMeter(progress: progress).frame(height: 10).padding(.horizontal, 24)
                }
                modePill(snapshot)
                PowerSwitch(isOn: snapshot.isFasting) { on in
                    Haptics.flip(on: on)
                    if on || !snapshot.requiresEndConfirmation, snapshot.settings.sounds { Chiptune.play(on ? [523, 659, 784] : [784, 523]) }
                    model.setFasting(on)
                }
                Button("I stopped eating earlier") { sheet = .backdate }
                    .font(.footnote)
                Text(EmberText.disclaimer)
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }
            .padding(20)
            .foregroundStyle(Theme.ink)
        }
        .onChange(of: snapshot.phase) { old, new in
            if snapshot.settings.sounds, let old, let new, new > old { Chiptune.play([659, 880, 1047]) }
        }
    }

    private var header: some View {
        HStack {
            Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "")
                .font(.system(.title2, design: .serif).weight(.semibold))
            Spacer()
            Button { sheet = .settings } label: {
                Image(systemName: "gearshape.fill").font(.title3).frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text("Settings"))
        }
    }

    private func screen(_ snapshot: EmberSnapshot) -> some View {
        let green = snapshot.settings.greenScreen
        return PixelSpriteView(kind: SpriteKind(snapshot.phase), animated: true, greenScreen: green)
            .padding(28)
            .frame(maxWidth: 360)
            .background(Theme.screen(green: green), in: RoundedRectangle(cornerRadius: 24))
            .overlay(alignment: .bottomTrailing) {
                if snapshot.settings.buddy {
                    EmberBuddyView(phase: snapshot.phase, greenScreen: green)
                        .frame(width: 48, height: 48)
                        .padding(10)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.ink.opacity(0.2), lineWidth: 6))
    }

    private func modePill(_ snapshot: EmberSnapshot) -> some View {
        Button { sheet = .presets } label: {
            HStack(spacing: 6) {
                Text(snapshot.preset.name)
                if let target = snapshot.targetHours {
                    Text("· \(target)h")
                }
                Image(systemName: "chevron.up.chevron.down").font(.caption2)
            }
            .font(.pixelLabel(.footnote))
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Theme.card, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// A chunky hardware slide switch.
struct PowerSwitch: View {
    let isOn: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        Button { onChange(!isOn) } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                RoundedRectangle(cornerRadius: 14).fill(isOn ? Theme.ember : Color.gray.opacity(0.35))
                RoundedRectangle(cornerRadius: 10)
                    .fill(Theme.card)
                    .shadow(radius: 2, y: 2)
                    .frame(width: 66, height: 54)
                    .overlay(Text(isOn ? "ON" : "OFF").font(.pixelLabel(.footnote)).foregroundStyle(Theme.ink))
                    .padding(5)
            }
            .frame(width: 140, height: 64)
            .animation(.snappy(duration: 0.2), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Fasting"))
        .accessibilityValue(Text(isOn ? "ON" : "OFF"))
        .accessibilityAddTraits(.isToggle)
    }
}
