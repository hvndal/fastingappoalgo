import SwiftUI

/// The "Right now" card: the checked wording for this hour. The sheet uses it, and wide layouts
/// can place it directly on the home screen.
struct RightNowCard: View {
    private let snapshot: EmberSnapshot
    private let onWhenToStop: () -> Void

    @State private var showsSure = false

    init(snapshot: EmberSnapshot, onWhenToStop: @escaping () -> Void) {
        self.snapshot = snapshot
        self.onWhenToStop = onWhenToStop
    }

    private var stage: StageCopy? {
        guard snapshot.isFasting, !snapshot.isDry else { return nil }
        return StageCopy.current(elapsedHours: snapshot.elapsedHours, heavyCarbs: snapshot.heavyCarbs)
    }

    var body: some View {
        let stage = self.stage
        let caution = stage?.isCaution ?? (snapshot.warning != nil)
        ScreenCard(border: caution ? Theme.danger : Theme.line, borderWidth: caution ? 2 : 1) {
            ScreenEyebrow(caution ? String(localized: "RIGHT NOW · CAUTION") : String(localized: "RIGHT NOW"),
                          color: caution ? Theme.danger : Theme.muted)
            Text(headline(stage)).font(.emberText(16, weight: .semibold))
            Text(text(stage)).font(.emberText(14))
            if let warning = snapshot.warning, stage?.isCaution != true {
                Text(warning)
                    .font(.emberText(14, weight: .semibold))
                    .foregroundStyle(Theme.danger)
            }
            links(stage)
            if showsSure, let stage, let howSure = stage.howSure {
                Text(howSure)
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.muted)
                    .screenFadeIn()
                SourceLink(stage: stage)
                    .screenFadeIn()
            }
        }
    }

    private func headline(_ stage: StageCopy?) -> String {
        if let stage { return stage.headline }
        return snapshot.isFasting ? String(localized: "Dry fast") : String(localized: "Eating")
    }

    private func text(_ stage: StageCopy?) -> String {
        if let stage { return stage.body }
        if !snapshot.isFasting {
            return String(localized: "The trail starts when you stop eating.")
        }
        return String(localized: "\(snapshot.elapsedText) into your fast. If you feel faint, confused or very unwell, end your fast and get medical help.")
    }

    private func links(_ stage: StageCopy?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            if stage?.howSure != nil {
                Button { showsSure.toggle() } label: {
                    ScreenLinkLabel(title: String(localized: "How sure is this?"))
                }
                .accessibilityValue(showsSure ? Text("Shown") : Text("Hidden"))
            }
            Spacer(minLength: 8)
            Button(action: onWhenToStop) {
                ScreenLinkLabel(title: String(localized: "When to stop"))
            }
        }
        .buttonStyle(.plain)
    }
}

/// The study a stage's wording rests on. Opening it needs a connection.
struct SourceLink: View {
    let stage: StageCopy

    var body: some View {
        if let source = stage.source {
            Link(destination: source.url) {
                Text("Source: \(source.label)")
                    .font(.emberText(11, weight: .medium, relativeTo: .caption2))
                    .underline()
                    .foregroundStyle(Theme.emberText)
                    .frame(minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
        }
    }
}

/// Opened from the status chip on the home screen. Present it with `.sheet`.
struct RightNowSheet: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var page: Page?

    private enum Page: Hashable {
        case whenToStop, timeline, ketosis
    }

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { timeline in
                content(model.snapshot(at: timeline.date))
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $page) { page in
                switch page {
                // Ending from here closes the whole sheet.
                case .whenToStop: WhenToStopView(onEnded: { dismiss() })
                case .timeline: WhatsHappeningView()
                case .ketosis: KetosisView()
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func content(_ snapshot: EmberSnapshot) -> some View {
        let food = !snapshot.isDry
        let stage = snapshot.isFasting && food
            ? StageCopy.current(elapsedHours: snapshot.elapsedHours, heavyCarbs: snapshot.heavyCarbs)
            : nil
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header(snapshot)
                RightNowCard(snapshot: snapshot) { page = .whenToStop }
                if stage == .ketosis || stage == .deep {
                    Button { page = .ketosis } label: {
                        ScreenLinkLabel(title: String(localized: "What is ketosis?"))
                    }
                    .buttonStyle(.plain)
                }
                if food {
                    Button { page = .timeline } label: {
                        ScreenLinkLabel(title: String(localized: "What's happening, hour by hour"))
                    }
                    .buttonStyle(.plain)
                }
                if stage?.isCaution == true {
                    EndFastButton { dismiss() }
                }
                Button("CLOSE") { dismiss() }
                    .buttonStyle(ScreenButtonStyle(primary: false))
                ScreenCaption()
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)
            .foregroundStyle(Theme.ink)
        }
    }

    private func header(_ snapshot: EmberSnapshot) -> some View {
        HStack(spacing: 12) {
            ScreenArtTile(rows: art(snapshot), size: 56, greenScreen: snapshot.settings.greenScreen)
            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.isFasting ? snapshot.elapsedText : String(localized: "Eating"))
                    .font(.emberDisplay(30, relativeTo: .title))
                Text(since(snapshot))
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func since(_ snapshot: EmberSnapshot) -> String {
        guard snapshot.isFasting else { return String(localized: "timer is off") }
        // A window fast counts from dawn or sunset, not from a meal.
        return snapshot.religious?.open != nil ? String(localized: "into your fast")
            : String(localized: "since your last meal")
    }

    private func art(_ snapshot: EmberSnapshot) -> [String] {
        guard snapshot.isFasting else { return SpriteKind.unlitLogs.frame(0) }
        if snapshot.isDry { return SpriteKind.crescentLantern.frame(0) }
        if EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours) {
            return SpriteKind.cautionLamp.frame(0)
        }
        return SpriteKind(snapshot.phase)
            .frame(0, morph: Morph.progress(elapsedHours: snapshot.elapsedHours,
                                            heavyCarbs: snapshot.heavyCarbs))
    }
}
