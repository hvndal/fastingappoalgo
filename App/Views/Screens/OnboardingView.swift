import SwiftUI

/// The first run: welcome, the two places, the phases, the safety notes to acknowledge, and an
/// optional reminders primer. Finishing it calls `acknowledgeSafety()`.
struct OnboardingView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = Page.welcome
    @State private var hasRead = false
    @State private var booting = !BootGate.played

    private enum Page: Int {
        case welcome, keys, phases, safety, reminders
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 16) { pageContent }
                        // A new page fades in. The safety notes are there at once.
                        .screenFadeIn(page != .safety)
                        .id(page)
                        .id("top")
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                }
                .onChange(of: page) { proxy.scrollTo("top", anchor: .top) }
            }
            footer
                .frame(maxWidth: 560)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
        .overlay {
            if booting {
                BootView(sounds: model.settings.sounds) {
                    withAnimation(.easeOut(duration: 0.2)) { booting = false }
                }
                .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private var pageContent: some View {
        switch page {
        case .welcome: welcome
        case .keys: keys
        case .phases: phases
        case .safety: safety
        case .reminders: reminders
        }
    }

    // MARK: Pages

    @ViewBuilder
    private var welcome: some View {
        ScreenGlass(height: 260) {
            PixelSpriteView(kind: .fed, animated: true).frame(width: 168, height: 168)
        }
        .overlay(alignment: .topLeading) {
            Text(verbatim: "EMBER LCD")
                .font(.emberPixel(11, relativeTo: nil))
                .foregroundStyle(Theme.glassText.opacity(0.6))
                .padding(14)
                .accessibilityHidden(true)
        }
        title(String(localized: "A TINY LIGHT FOR YOUR FAST"))
        Text("See the estimated metabolic window from the time since your last meal.")
            .font(.emberText(16))
            .foregroundStyle(Theme.muted)
        Text("No account. No history. Works offline.")
            .font(.emberText(16, weight: .semibold))
    }

    @ViewBuilder
    private var keys: some View {
        title(String(localized: "TWO KEYS. THAT IS IT."))
        HStack(spacing: 14) {
            key(String(localized: "I ATE"), rows: SpriteData.soupPot[0])
            key(String(localized: "NOT EATING"), rows: SpriteData.unlitLogs[0])
        }
        .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 14) {
            ScreenStep(number: 1, title: String(localized: "NOT EATING"),
                       detail: String(localized: "Tap after your last bite. The timer starts."))
            ScreenStep(number: 2, title: String(localized: "I ATE"),
                       detail: String(localized: "Tap when you eat again. The timer stops."))
            ScreenStep(number: 3, title: String(localized: "Forgot to tap?"),
                       detail: String(localized: "Use “I stopped eating earlier” and set the time."))
        }
        .multilineTextAlignment(.leading)
    }

    private func key(_ label: String, rows: [String]) -> some View {
        VStack(spacing: 6) {
            PixelGrid(rows: rows).frame(width: 56, height: 56)
            Text(label).font(.emberPixel(16, bold: true, relativeTo: .headline))
        }
        .foregroundStyle(Theme.cream)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Theme.earth, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var phases: some View {
        title(String(localized: "WHAT THE GLOW MEANS"))
        phaseRow(.fed, String(localized: "FED · 0–5h"), String(localized: "Digesting & refueled"))
        phaseRow(.settling, String(localized: "SETTLING · 5–12h"), String(localized: "Insulin & glucose calming"))
        phaseRow(.fatBurn, String(localized: "FAT BURN · 12–18h"), String(localized: "Shifting toward stored fuel"))
        phaseRow(.ketosis, String(localized: "KETOSIS · 18–24h"), String(localized: "Ketones usually rising"))
        phaseRow(.deep, String(localized: "DEEP · 24h+"), String(localized: "Past 24 hours. Check with a doctor first."))
        ScreenCaption(text: String(localized: "Estimated windows from elapsed time. Bodies differ."))
    }

    private func phaseRow(_ phase: FastingPhase, _ label: String, _ detail: String) -> some View {
        ScreenCard {
            HStack(spacing: 14) {
                ScreenArtTile(rows: SpriteKind(phase).frame(0), size: 56)
                VStack(alignment: .leading, spacing: 4) {
                    Text(label).font(.emberPixel(12, relativeTo: .caption))
                    Text(detail).font(.emberText(14)).foregroundStyle(Theme.muted)
                }
                .multilineTextAlignment(.leading)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var safety: some View {
        title(String(localized: "BEFORE YOU START"))
        Text("EmberState is not a medical app.")
            .font(.emberText(16, weight: .semibold))
        ScreenCard {
            Text("Ask a doctor first if you:").font(.emberText(14, weight: .semibold))
            DoctorFirstList()
            Text(EmberText.doNotFast).font(.emberText(14, weight: .semibold))
        }
        .multilineTextAlignment(.leading)
        ScreenWarningCard(title: String(localized: "Stop and get help if"),
                          text: String(localized: "you feel faint or confused, have chest pain or a racing heart, or severe weakness."))
            .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private var reminders: some View {
        title(String(localized: "QUIET REMINDERS?"))
        Text("Optional. Change them any time in Settings.")
            .font(.emberText(16))
            .foregroundStyle(Theme.muted)
        preview(SpriteData.ketosis[0], String(localized: "Phase note"), "18h",
                String(localized: "18h in — ketones usually rising."))
        preview(SpriteData.saltShaker[0], String(localized: "Salt & water"), "24h",
                String(localized: "Pinch of salt & water if you feel flat."))
        VStack(alignment: .leading, spacing: 14) {
            ScreenStep(number: 1, title: String(localized: "Phase notes at 12, 18 and 24h"),
                       detail: String(localized: "Silent."))
            ScreenStep(number: 2, title: String(localized: "Salt & water at 18, 24, 36 and 48h"),
                       detail: String(localized: "Skip extra salt with blood pressure, kidney or heart problems."))
            ScreenStep(number: 3, title: String(localized: "Never during a dry fast"),
                       detail: String(localized: "No drink or salt prompts."))
        }
        .multilineTextAlignment(.leading)
    }

    private func preview(_ rows: [String], _ name: String, _ time: String, _ text: String) -> some View {
        ScreenCard {
            HStack(spacing: 12) {
                ScreenArtTile(rows: rows, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(name).font(.emberText(16, weight: .semibold))
                        Spacer()
                        Text(verbatim: time).font(.emberText(12)).foregroundStyle(Theme.muted)
                    }
                    Text(text).font(.emberText(14))
                }
                .multilineTextAlignment(.leading)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.emberDisplay(44))
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Footer

    @ViewBuilder
    private var footer: some View {
        VStack(spacing: 10) {
            if page == .safety {
                Button { hasRead.toggle() } label: {
                    HStack(spacing: 10) {
                        Image(systemName: hasRead ? "checkmark.square.fill" : "square")
                            .font(.system(size: 26))
                            .foregroundStyle(hasRead ? Theme.ember : Theme.muted)
                            .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                            .animation(reduceMotion ? nil : .default, value: hasRead)
                        Text("I have read this").font(.emberText(16, weight: .semibold))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(hasRead ? .isSelected : [])
            }
            if page == .reminders {
                Button("TURN ON REMINDERS") {
                    Task {
                        _ = await NotificationScheduler.requestAuthorization()
                        model.acknowledgeSafety()
                    }
                }
                .buttonStyle(ScreenButtonStyle())
                Button("SKIP") {
                    model.update {
                        $0.phaseAlerts = false
                        $0.electrolytes = false
                    }
                    model.acknowledgeSafety()
                }
                .buttonStyle(ScreenButtonStyle(primary: false))
            } else {
                dots
                Button("CONTINUE") {
                    page = Page(rawValue: page.rawValue + 1) ?? .reminders
                }
                .buttonStyle(ScreenButtonStyle())
                .disabled(page == .safety && !hasRead)
            }
        }
    }

    private var dots: some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { index in
                Rectangle()
                    .fill(index == page.rawValue ? Theme.ember : Theme.line)
                    .frame(width: index == page.rawValue ? 20 : 8, height: 8)
            }
        }
        .animation(reduceMotion ? nil : EmberMotion.entering, value: page)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Page \(page.rawValue + 1) of 4"))
    }
}

/// Who should talk to a doctor before fasting, as a bulleted list.
struct DoctorFirstList: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(EmberText.doctorFirst, id: \.self) { line in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Rectangle().fill(Theme.ember).frame(width: 6, height: 6).accessibilityHidden(true)
                    Text(line).font(.emberText(14))
                }
            }
        }
    }
}
