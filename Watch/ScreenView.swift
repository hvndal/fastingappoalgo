import SwiftUI

/// The screens shown over the home screen. The system's close button leaves each one.
struct ScreenView: View {
    let screen: WatchModel.Screen

    @EnvironmentObject private var model: WatchModel

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                content
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 6)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .safety(let thenBackdate):
            safety(thenBackdate: thenBackdate)
        case .started:
            art(SpriteData.fed, size: 80)
            headline(String(localized: "Fast started"))
            paragraph(String(localized: "Counting from now"))
            KeyButton(title: String(localized: "UNDO"), primary: false) { model.undoStart() }
                .task { await dismissSoon() }
        case .ended(let ended):
            art(SpriteData.unlitLogs, size: 80)
            headline(String(localized: "Fast ended"))
            paragraph(String(localized: "Enjoy your meal."))
            KeyButton(title: String(localized: "UNDO"), primary: false) { model.undoEnd(ended) }
                .task { await dismissSoon() }
        case .refeed:
            art(SpriteData.brothBowl, size: 72)
            headline(String(localized: "Start light"))
            paragraph(String(localized: "Broth or eggs before a heavy meal."))
            KeyButton(title: String(localized: "OK")) { model.screen = nil }
        case .confirmEnd:
            confirmEnd
        case .confirmChange(let date):
            headline(String(localized: "Change the start time?"))
            paragraph(EmberText.longFastWarning)
            HoldToConfirmButton(title: String(localized: "HOLD TO CHANGE"),
                                accessibilityTitle: String(localized: "Change the start time")) {
                model.confirmChange(to: date)
            }
            footnote(String(localized: "Press and hold. Letting go early cancels."))
            KeyButton(title: String(localized: "GO BACK"), primary: false) { model.screen = nil }
        case .earlyEnd:
            earlyEnd
        case .backdate:
            BackdateScreen()
        case .electrolytes:
            art(SpriteData.saltShaker, size: 48)
            paragraph(String(localized: "Pinch of salt & water if you feel flat."))
            footnote(String(localized: "Skip extra salt with blood pressure, kidney or heart problems."))
            KeyButton(title: String(localized: "OK")) { model.screen = nil }
        case .stop:
            stop
        case .unwell:
            headline(String(localized: "Feeling unwell?"))
            paragraph(String(localized: "If you feel faint, confused or very unwell, get medical help."))
            footnote(String(localized: "You can end this fast now. Your health comes first."))
            KeyButton(title: String(localized: "I ATE")) {
                if model.snapshot().requiresEndConfirmation {
                    model.screen = .confirmEnd
                } else {
                    model.end()
                }
            }
        }
    }

    // MARK: - Longer screens

    @ViewBuilder
    private var confirmEnd: some View {
        let snapshot = model.snapshot()
        headline(EmberText.endLongTitle)
        paragraph(EmberText.endLongBody(hours: Int(snapshot.guardElapsedHours), isDry: snapshot.isDry))
        HoldToConfirmButton(title: String(localized: "HOLD · I ATE"),
                            accessibilityTitle: String(localized: "End fast, I ate")) {
            model.confirmEnd()
        }
        footnote(String(localized: "Press and hold. Letting go early cancels."))
        KeyButton(title: String(localized: "GO BACK"), primary: false) { model.screen = nil }
    }

    private var comfort: String {
        if case .ramadan? = model.snapshot().religious?.mode {
            return String(localized: "That's okay. Ramadan mode carries on tomorrow.")
        }
        return String(localized: "That's okay. Your health comes first.")
    }

    /// Ending a dry window before its end.
    @ViewBuilder
    private var earlyEnd: some View {
        headline(String(localized: "End today's fast?"))
        paragraph(comfort)
        KeyButton(title: String(localized: "END FAST")) {
            model.screen = nil
            model.end()
        }
        KeyButton(title: String(localized: "KEEP FASTING"), primary: false) { model.screen = nil }
    }

    @ViewBuilder
    private var stop: some View {
        let isDry = model.snapshot().isDry
        Text("TIME TO STOP")
            .font(.emberPixel(11, bold: true))
            .foregroundStyle(Theme.ember)
        if isDry {
            headline(EmberText.dryStop)
        } else {
            headline(String(localized: "72h is the limit."))
            paragraph(String(localized: "Eat something light and talk to your doctor. Get help if faint or confused."))
        }
        KeyButton(title: String(localized: "I ATE")) { model.tapAte() }
    }

    @ViewBuilder
    private func safety(thenBackdate: Bool) -> some View {
        headline(String(localized: "Before you fast"))
        paragraph(String(localized: "Talk to a doctor first if you:"))
        VStack(alignment: .leading, spacing: 6) {
            ForEach(EmberText.doctorFirst, id: \.self) { item in
                HStack(alignment: .top, spacing: 6) {
                    Rectangle().fill(Theme.ember).frame(width: 5, height: 5).padding(.top, 6)
                        .accessibilityHidden(true)
                    Text(item).font(.emberText(14))
                }
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        Text(EmberText.doNotFast).font(.emberText(14, weight: .semibold))
        paragraph(String(localized: "Stop and get medical help if you faint, feel confused, have chest pain or a racing heart, or feel very weak."))
        footnote(EmberText.caption)
        KeyButton(title: String(localized: "I UNDERSTAND")) {
            model.acknowledgeSafety(thenBackdate: thenBackdate)
        }
    }

    // MARK: - Pieces

    private func art(_ frames: [[String]], size: CGFloat) -> some View {
        FramesView(frames: frames, greenScreen: model.snapshot().settings.greenScreen)
            .frame(width: size, height: size)
    }

    private func headline(_ text: String) -> some View {
        Text(text).font(.emberText(19, weight: .semibold, relativeTo: .headline))
    }

    private func paragraph(_ text: String) -> some View {
        Text(text).font(.emberText(14))
    }

    private func footnote(_ text: String) -> some View {
        Text(text).font(.emberText(12, relativeTo: .footnote)).foregroundStyle(Theme.muted)
    }

    /// The "Undo" screens leave by themselves after eight seconds.
    private func dismissSoon() async {
        try? await Task.sleep(for: .seconds(8))
        if !Task.isCancelled { model.screen = nil }
    }
}

/// A chunky key: ember for the main action, stone for the rest.
private struct KeyButton: View {
    let title: String
    var primary = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.emberPixel(14, bold: true, relativeTo: .headline))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(primary ? Theme.onEmber : Theme.cream)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(primary ? Theme.ember : Theme.earth, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// "I stopped eating earlier", in steps of 15 minutes.
private struct BackdateScreen: View {
    @EnvironmentObject private var model: WatchModel
    @State private var minutesAgo = 60

    private static let step = 15
    private static let longest = 72 * 60

    var body: some View {
        let date = Date.now.addingTimeInterval(-Double(minutesAgo) * 60)
        VStack(spacing: 8) {
            Text("I stopped eating")
                .font(.emberText(14))
            Text(String(localized: "\(minutesAgo / 60)h \(minutesAgo % 60, specifier: "%02d")m"))
                .font(.emberDisplay(40))
                .foregroundStyle(Theme.ember)
            Text("ago, at \(date.formatted(date: .omitted, time: .shortened))")
                .font(.emberText(12))
                .foregroundStyle(Theme.muted)
            HStack(spacing: 8) {
                stepper(String(localized: "– 15m"), spoken: String(localized: "15 minutes less"),
                        by: -Self.step)
                stepper(String(localized: "+ 15m"), spoken: String(localized: "15 minutes more"),
                        by: Self.step)
            }
            KeyButton(title: String(localized: "SAVE")) {
                model.backdate(to: Date.now.addingTimeInterval(-Double(minutesAgo) * 60))
            }
        }
        .onAppear {
            guard let start = SharedStore.shared.startTime else { return }
            minutesAgo = min(Self.longest, max(0, Int(Date.now.timeIntervalSince(start) / 60)))
        }
    }

    private func stepper(_ title: String, spoken: String, by amount: Int) -> some View {
        Button {
            minutesAgo = min(Self.longest, max(0, minutesAgo + amount))
        } label: {
            Text(title)
                .font(.emberText(14, weight: .medium))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Theme.earth, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(spoken))
    }
}
