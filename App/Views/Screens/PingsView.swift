import SwiftUI
import UIKit
import UserNotifications

/// Phase notes and salt-and-water pings. Custom times are part of the unlock.
struct PingsView: View {
    @EnvironmentObject private var model: EmberModel
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var denied = false

    /// "At 18, 24, 36 and 48 hours", for the hours that will really be used.
    @MainActor
    static func summary(model: EmberModel, unlocked: Bool) -> String {
        let hours = effectiveHours(model: model, unlocked: unlocked)
        guard !hours.isEmpty else { return String(localized: "No pings yet") }
        let list = hours.map(String.init).formatted(.list(type: .and))
        return String(localized: "At \(list) hours")
    }

    @MainActor
    static func effectiveHours(model: EmberModel, unlocked: Bool) -> [Int] {
        unlocked ? Set(model.settings.electrolyteHours).sorted() : ReminderOptions.defaultElectrolyteHours
    }

    /// Asks when a reminder is switched on, then plans them again.
    static func allowNotifications() {
        Task {
            _ = await NotificationScheduler.requestAuthorization()
            await FastController.refresh()
        }
    }

    var body: some View {
        ScreenScaffold(String(localized: "Pings")) {
            if denied {
                ScreenCard(border: Theme.danger, borderWidth: 2) {
                    Text("Notifications are off")
                        .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                        .accessibilityAddTraits(.isHeader)
                    Text("Turn them on in iOS Settings to get phase alerts and pings. The timer works without them.")
                        .font(.emberText(16))
                }
                .screenFadeIn()
                Button("OPEN SETTINGS") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
                .buttonStyle(ScreenButtonStyle())
            }

            ScreenEyebrow(String(localized: "PHASE ALERTS · SILENT"))
            SettingToggle(title: String(localized: "Phase alerts"),
                          detail: String(localized: "At \(hour(.fatBurn)), \(hour(.ketosis)) and \(hour(.deep)) hours"),
                          isOn: setting(\.phaseAlerts))

            ScreenEyebrow(String(localized: "SALT AND WATER"))
            SettingToggle(title: String(localized: "Electrolyte pings"),
                          detail: Self.summary(model: model, unlocked: purchases.isUnlocked),
                          isOn: setting(\.electrolytes))
            NavigationLink {
                if purchases.isUnlocked { CustomPingsView() } else { UnlockView() }
            } label: {
                ScreenRow(String(localized: "Custom ping times"), detail: String(localized: "Pick your own hours")) {
                    if purchases.isUnlocked { ScreenChevron() } else { ScreenLockBadge() }
                }
            }
            .buttonStyle(.plain)

            // No water or salt picture inside a dry window.
            if model.snapshot(at: .now).allowsDrinkPrompts {
                ScreenEyebrow(String(localized: "PREVIEW"))
                preview
            }
            ScreenCaption(text: String(localized: "Skip extra salt with blood pressure, kidney or heart problems. Paused during dry fasts."))
        }
        .task(id: scenePhase) { await check() }
    }

    private var preview: some View {
        HStack(spacing: 12) {
            ScreenArtTile(rows: SpriteData.saltShaker[0], size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Electrolytes").font(.emberText(14, weight: .semibold))
                Text("Pinch of salt & water if you feel flat.").font(.emberText(14))
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.glassText)
        .padding(12)
        .background(Theme.glass, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private func check() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        denied = settings.authorizationStatus == .denied
    }

    private func hour(_ phase: FastingPhase) -> Int {
        Int(PhaseEngine.startHour(of: phase, heavyCarbs: model.heavyCarbs))
    }

    private func setting(_ keyPath: WritableKeyPath<EmberSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: keyPath] },
                set: { value in
                    model.update { $0[keyPath: keyPath] = value }
                    if value { Self.allowNotifications() }
                })
    }
}

/// The user's own salt-and-water hours, from the list the reminder plan accepts.
struct CustomPingsView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var hours: [Int] { Set(model.settings.electrolyteHours).sorted() }

    private var unused: [Int] {
        ReminderOptions.selectableElectrolyteHours.filter { !hours.contains($0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeaderBar(title: String(localized: "Custom pings"))
            List {
                Group {
                    if hours.isEmpty {
                        VStack(spacing: 10) {
                            Text("NO PINGS YET").font(.emberDisplay(44))
                            Text("Add an hour and EmberState will nudge you then.").font(.emberText(16))
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .screenFadeIn()
                    } else {
                        ScreenEyebrow(String(localized: "YOUR PINGS"))
                        ForEach(hours, id: \.self) { hour in
                            row(hour)
                                .swipeActions {
                                    Button("Remove", role: .destructive) { remove(hour) }
                                }
                        }
                    }
                    Button("ADD A PING") {
                        if let next = unused.first { replace(nil, with: next) }
                    }
                    .buttonStyle(ScreenButtonStyle(primary: false))
                    .disabled(unused.isEmpty)
                    ScreenCaption(text: String(localized: "Paused during dry fasts. Skip extra salt with blood pressure, kidney or heart problems."))
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // The list closes the gap. With Reduce Motion rows change in place.
            .animation(reduceMotion ? nil : EmberMotion.entering, value: hours)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func row(_ hour: Int) -> some View {
        let earlier = unused.last { $0 < hour }
        let later = unused.first { $0 > hour }
        return ScreenRow(String(localized: "After \(hour) hours"),
                         detail: String(localized: "Pinch of salt and water")) {
            HStack(spacing: 0) {
                step("minus", to: earlier, from: hour, label: Text("Earlier"))
                Theme.line.frame(width: 1, height: 22)
                step("plus", to: later, from: hour, label: Text("Later"))
            }
            .background(Theme.line.opacity(0.5), in: Capsule())
        }
    }

    private func step(_ symbol: String, to new: Int?, from old: Int, label: Text) -> some View {
        Button {
            if let new { replace(old, with: new) }
        } label: {
            Image(systemName: symbol).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        // Borderless, so each button takes only its own taps inside a list row.
        .buttonStyle(.borderless)
        .tint(Theme.ink)
        .disabled(new == nil)
        .accessibilityLabel(label)
    }

    private func replace(_ old: Int?, with new: Int) {
        model.update {
            $0.electrolyteHours.removeAll { $0 == old || $0 == new }
            $0.electrolyteHours.append(new)
            $0.electrolyteHours.sort()
        }
    }

    private func remove(_ hour: Int) {
        model.update { $0.electrolyteHours.removeAll { $0 == hour } }
    }
}

/// Salt and water: what, when and who should skip it. Paused inside a dry fast.
struct ElectrolytesView: View {
    @EnvironmentObject private var model: EmberModel
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScreenScaffold(String(localized: "Salt and water")) {
            if model.snapshot(at: .now).allowsDrinkPrompts {
                guide
            } else {
                paused
            }
            ScreenCaption()
        }
    }

    @ViewBuilder
    private var guide: some View {
        ScreenGlass(height: 100) {
            HStack(spacing: 40) {
                PixelGrid(rows: SpriteData.saltShaker[0]).frame(width: 64, height: 64)
                PixelGrid(rows: SpriteData.waterGlass[0]).frame(width: 64, height: 64)
            }
        }
        ScreenEyebrow(String(localized: "WHAT"))
        Text("Water, and a pinch of salt if you feel flat. For anything more, ask a doctor or pharmacist.")
            .font(.emberText(16))
        let hours = PingsView.effectiveHours(model: model, unlocked: purchases.isUnlocked)
        if model.settings.electrolytes && !hours.isEmpty {
            ScreenEyebrow(String(localized: "WHEN · PINGS AT THESE HOURS"))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56))], spacing: 10) {
                ForEach(hours, id: \.self) { hour in
                    Text("\(hour)h")
                        .font(.emberText(16, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.ember, lineWidth: 2))
                }
            }
        } else {
            ScreenEyebrow(String(localized: "WHEN · PINGS ARE OFF"))
        }
        ScreenWarningCard(title: String(localized: "Skip extra salt if"),
                          text: String(localized: "You have blood pressure, kidney or heart problems."))
        ScreenCard {
            Text("During a dry fast")
                .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                .accessibilityAddTraits(.isHeader)
            Text("Nothing to eat or drink. These tips come back when the fast ends.")
                .font(.emberText(16))
        }
    }

    /// No water or salt art here.
    @ViewBuilder
    private var paused: some View {
        Text("PAUSED FOR YOUR DRY FAST")
            .font(.emberDisplay(44))
            .accessibilityAddTraits(.isHeader)
        Text("Tips come back after your fast ends. If you feel faint or confused, stop and get help.")
            .font(.emberText(16))
        Button("BACK") { dismiss() }
            .buttonStyle(ScreenButtonStyle())
    }
}
