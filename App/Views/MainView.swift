import SwiftUI

/// The root screen: home, and everything that opens over it.
struct MainView: View {
    @EnvironmentObject private var model: EmberModel
    @State private var sheet: HomeSheet?
    /// "I ate" inside a dry window that is still open.
    @State private var confirmingEarly = false
    @State private var darkSky = false

    var body: some View {
        HomeView(open: { sheet = $0 }, askEarlyEnd: { confirmingEarly = true }, darkSky: $darkSky)
            .background(Theme.paper.ignoresSafeArea())
            .overlay {
                // Together with the sheet's own dimming this gives the darker scrim behind
                // the hold-to-end sheet.
                Color.black
                    .opacity(model.isConfirmingEnd ? 0.45 : 0)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .animation(.easeOut(duration: 0.2), value: model.isConfirmingEnd)
            }
            .sheet(item: $sheet) { item in
                switch item {
                case .settings: SettingsView()
                case .backdate: BackdateView()
                case .rightNow: RightNowSheet()
                case .whenToStop: WhenToStopView()
                case .unwell: ReligiousUnwellSheet()
                case .religious: ReligiousHomeView()
                }
            }
            .sheet(isPresented: $model.isConfirmingEnd) { longFast }
            .alert(Text("End today's fast?"), isPresented: $confirmingEarly) {
                Button("End fast") { endEarly() }
                Button("Keep fasting", role: .cancel) {}
            } message: {
                Text(earlyEndMessage)
            }
            // An overlay, not a cover: a cover slides up after home has already been drawn, which
            // shows home first and hides most of the first-run boot.
            .overlay {
                Group {
                    if !model.safetyAcknowledged {
                        SafetyView(isOnboarding: true)
                            .accessibilityAddTraits(.isModal)
                            .transition(.opacity)
                    }
                }
                .animation(.easeOut(duration: EmberMotion.fade), value: model.safetyAcknowledged)
            }
            // "I ATE" on a widget or the Live Activity, where ending needs a confirmation.
            .onOpenURL { url in
                guard url.scheme == "emberstate", url.host() == "ate" else { return }
                askToEnd()
            }
            // Ended from a control, Siri or the watch while the question was open.
            .onChange(of: model.startTime) { _, _ in dropStaleQuestions() }
            .onChange(of: model.religiousEndedAt) { _, _ in dropStaleQuestions() }
            .modifier(HomeStatusBar(darkSky: darkSky,
                                    covered: sheet != nil || model.isConfirmingEnd || confirmingEarly
                                        || model.breakFastHours != nil || !model.safetyAcknowledged))
    }

    /// Opening a link never ends a fast. It only shows the question the fast would need.
    private func askToEnd() {
        model.reload()
        guard model.safetyAcknowledged else { return }
        let wasCovered = sheet != nil
        sheet = nil
        Task { @MainActor in
            // A second sheet cannot open while the first is still closing.
            if wasCovered { try? await Task.sleep(for: .milliseconds(600)) }
            let snapshot = model.snapshot(at: .now)
            guard snapshot.isFasting else { return }
            if snapshot.requiresEndConfirmation {
                model.isConfirmingEnd = true
            } else if snapshot.isDry && snapshot.religious?.current != nil {
                confirmingEarly = true
            }
        }
    }

    private var longFast: some View {
        let snapshot = model.snapshot(at: .now)
        return LongFastSheet(hours: Int(snapshot.guardElapsedHours), isDry: snapshot.isDry) {
            if snapshot.settings.sounds { Chiptune.play([784, 523]) }
            model.confirmEndFast()
            announceEnd()
        } goBack: {
            model.isConfirmingEnd = false
        }
    }

    private var earlyEndMessage: String {
        switch ReligiousMode(presetID: model.selectedMode) {
        case .ramadan?: return String(localized: "That's okay. Ramadan mode carries on tomorrow.")
        case .jewish?: return String(localized: "That's okay. Health comes first.")
        case .custom?, nil: return String(localized: "That's okay. Your window carries on next time.")
        }
    }

    /// Only from the alert's "End fast". A fast that has meanwhile reached 24 hours is not
    /// ended here: `setFasting` opens the hold-to-confirm instead.
    private func endEarly() {
        let snapshot = model.snapshot(at: .now)
        if !snapshot.requiresEndConfirmation {
            Haptics.flip(on: false)
            if snapshot.settings.sounds { Chiptune.play([784, 523]) }
            announceEnd()
        }
        model.setFasting(false)
    }

    private func announceEnd() {
        AccessibilityNotification.Announcement(String(localized: "Timer stopped. I ate.")).post()
    }

    private func dropStaleQuestions() {
        guard !model.snapshot(at: .now).isFasting else { return }
        model.isConfirmingEnd = false
        confirmingEarly = false
    }
}
