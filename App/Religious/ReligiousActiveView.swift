import SwiftUI

/// What a religious or custom mode is showing right now.
enum ReligiousMoment {
    /// A dry fast of 30 hours or more.
    case overdue(FastWindow?)
    case inside(FastWindow)
    /// Over: still being counted, or broken a short while ago.
    case ended(FastWindow)
    /// Between windows, with the next one.
    case waiting(FastWindow)
    case unknown

    /// How long after a window the break-fast screen stays once "I ate" was tapped.
    private static let breakFastHours = 2.0

    init(_ snapshot: EmberSnapshot) {
        let status = snapshot.religious
        if snapshot.isDry && snapshot.warning != nil {
            self = .overdue(status?.open)
        } else if let current = status?.current {
            self = .inside(current)
        } else if let open = status?.open {
            self = .ended(open)
        } else if !snapshot.isFasting, let latest = status?.latest, snapshot.now >= latest.end,
                  snapshot.now.timeIntervalSince(latest.end) < Self.breakFastHours * 3600 {
            self = .ended(latest)
        } else if let next = status?.next {
            self = .waiting(next)
        } else {
            self = .unknown
        }
    }

    var window: FastWindow? {
        switch self {
        case .overdue(let window): return window
        case .inside(let window), .ended(let window), .waiting(let window): return window
        case .unknown: return nil
        }
    }
}

/// The countdown screen of a mode that is on, with the I ATE and NOT EATING keys.
struct ReligiousActiveView: View {
    let mode: ReligiousMode

    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingEarly = false
    @State private var holdingToEnd = false
    @State private var unwell = false

    init(mode: ReligiousMode) { self.mode = mode }

    var body: some View {
        TimelineView(.everyMinute) { _ in
            screen(model.snapshot(at: .now))
        }
        .alert(Text("End today's fast?"), isPresented: $confirmingEarly) {
            Button("End fast") { end() }
            Button("Keep fasting", role: .cancel) {}
        } message: {
            Text(earlyEndMessage)
        }
        .sheet(isPresented: $holdingToEnd) { ReligiousLongEndSheet() }
        .sheet(isPresented: $unwell) { ReligiousUnwellSheet() }
        .task(id: model.lastEnded) {
            // "Undo" stays for a few seconds only.
            guard model.lastEnded != nil else { return }
            try? await Task.sleep(for: .seconds(8))
            if !Task.isCancelled { model.forgetEnded() }
        }
    }

    // MARK: - Actions

    private var earlyEndMessage: String {
        switch mode {
        case .ramadan: return String(localized: "That's okay. Ramadan mode carries on tomorrow.")
        case .jewish: return String(localized: "That's okay. Health comes first.")
        case .custom: return String(localized: "That's okay. Your window carries on next time.")
        }
    }

    private func iAte() {
        let snapshot = model.snapshot(at: .now)
        guard snapshot.isFasting else { return }
        if snapshot.requiresEndConfirmation {
            holdingToEnd = true
        } else if snapshot.religious?.current != nil && snapshot.religious?.open != nil {
            confirmingEarly = true
        } else {
            end()
        }
    }

    private func end() {
        // The alert may have stayed open long enough for the fast to need a hold.
        let snapshot = model.snapshot(at: .now)
        if snapshot.requiresEndConfirmation {
            holdingToEnd = true
            return
        }
        Haptics.flip(on: false)
        if snapshot.settings.sounds { Chiptune.play([784, 523]) }
        model.setFasting(false)
    }

    private func notEating() {
        Haptics.flip(on: true)
        if model.settings.sounds { Chiptune.play([523, 659, 784]) }
        model.setFasting(true)
    }

    // MARK: - Screen

    private func screen(_ snapshot: EmberSnapshot) -> some View {
        let moment = ReligiousMoment(snapshot)
        return ReligiousScreen(title: title(moment), caption: true) {
            switch moment {
            case .overdue:
                overdue(snapshot)
            case .inside(let window):
                inside(window, snapshot)
            case .ended(let window):
                ended(window, snapshot)
            case .waiting(let next):
                waiting(next, snapshot)
            case .unknown:
                ReligiousCard(title: String(localized: "No times to show"),
                              text: String(localized: "Sun times could not be worked out here. Try a nearby city."))
                ReligiousPlaceRow()
                if snapshot.isFasting { keys(snapshot) }
            }
        } bottom: {
            settingsLinks
        }
    }

    private func title(_ moment: ReligiousMoment) -> String {
        if case .overdue = moment { return String(localized: "Time to stop") }
        switch mode {
        case .ramadan: return String(localized: "Ramadan")
        case .custom: return String(localized: "Your window")
        case .jewish:
            let fast = moment.window.flatMap { ReligiousTimes.jewishFast(for: $0, settings: model.religious) }
            return fast?.title ?? String(localized: "Jewish fast days")
        }
    }

    @ViewBuilder
    private var settingsLinks: some View {
        switch mode {
        case .ramadan:
            NavigationLink(value: ReligiousRoute.ramadanSettings) {
                ReligiousLinkLabel(String(localized: "Place, method and reminders"))
            }
        case .custom:
            NavigationLink(value: ReligiousRoute.customSettings) {
                ReligiousLinkLabel(String(localized: "Change your window"))
            }
        case .jewish:
            NavigationLink(value: ReligiousRoute.location) {
                ReligiousLinkLabel(String(localized: "Change place"))
            }
            Button {
                model.stopReligiousMode()
                dismiss()
            } label: {
                ReligiousLinkLabel(String(localized: "Turn off fast days"))
            }
        }
    }

    // MARK: - Moments

    @ViewBuilder
    private func overdue(_ snapshot: EmberSnapshot) -> some View {
        ReligiousSunTrack(sky: .at(snapshot.now, place: model.religious.place))
        countdown(String(localized: "30h+"), caption: String(localized: "without water"),
                  spoken: String(localized: "More than 30 hours without water"))
        ReligiousCard(title: String(localized: "Please stop now"), isWarning: true, text: EmberText.dryStop)
        keys(snapshot)
        ReligiousNote(snapshot.requiresEndConfirmation
                      ? String(localized: "Tap I ATE, then hold to end the fast.")
                      : String(localized: "Tap I ATE to end the fast."), centered: true)
        unwellLink
    }

    @ViewBuilder
    private func inside(_ window: FastWindow, _ snapshot: EmberSnapshot) -> some View {
        if case .ramadan = mode {
            HStack {
                chip(snapshot)
                Spacer(minLength: 8)
                Text("\(placeName) · today's times")
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.trailing)
            }
        }
        sky(snapshot)
        times(left: (startLabel(window), window.start), right: (endLabel, window.end)) {
            if mode != .ramadan {
                VStack(spacing: 4) {
                    chip(snapshot)
                    Text(subtitle(window))
                        .font(.emberText(12, relativeTo: .caption))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                }
            }
        }
        countdown(ReligiousTimes.countdown(to: window.end, now: snapshot.now), caption: untilEnd,
                  spoken: "\(ReligiousTimes.spokenCountdown(to: window.end, now: snapshot.now)) \(untilEnd)")
        stageRow(snapshot)
        if !snapshot.isDry && snapshot.requiresEndConfirmation {
            ReligiousCard(title: String(localized: "Past 24 hours"), isWarning: true,
                          text: EmberText.longFastWarning)
        }
        keys(snapshot)
        undoLink
        unwellLink
        if case .custom = mode, snapshot.isDry {
            ReligiousNote(String(localized: "Dry window: drink and salt reminders are off."), centered: true)
        }
    }

    @ViewBuilder
    private func ended(_ window: FastWindow, _ snapshot: EmberSnapshot) -> some View {
        let time = ReligiousTimes.time(window.end, model.religious)
        switch mode {
        case .ramadan:
            ReligiousPixelWindow(frames: SpriteData.dates)
            ReligiousHeadline(String(localized: "IFTAR"), size: 40, alignment: .center)
            ReligiousNote(String(localized: "The sun has set. You can eat now."), centered: true)
        case .jewish:
            ReligiousPixelWindow(frames: SpriteData.appleAndHoney)
            ReligiousHeadline(String(localized: "THE FAST HAS ENDED"), alignment: .center)
            ReligiousNote(String(localized: "Nightfall \(time) · \(placeName)"), centered: true)
        case .custom:
            ReligiousPixelWindow(frames: SpriteData.sunset)
            ReligiousHeadline(String(localized: "YOUR WINDOW HAS ENDED"), alignment: .center)
            ReligiousNote(String(localized: "Ended \(time) · \(placeName)"), centered: true)
        }
        keys(snapshot)
        if snapshot.isFasting {
            ReligiousNote(snapshot.requiresEndConfirmation
                          ? String(localized: "Tap I ATE, then hold to end the fast.")
                          : String(localized: "Tap I ATE when you break your fast."), centered: true)
        }
        undoLink
        ReligiousCard(title: String(localized: "Start gently"),
                      icon: snapshot.allowsDrinkPrompts ? SpriteData.waterGlass : SpriteData.forkAndSpoon,
                      text: breakFastAdvice(snapshot))
        if snapshot.isFasting { unwellLink }
    }

    private func breakFastAdvice(_ snapshot: EmberSnapshot) -> String {
        guard snapshot.allowsDrinkPrompts else {
            return String(localized: "Start with something small, then your meal.")
        }
        let first = String(localized: "Sip water first, then eat something small.")
        return snapshot.settings.electrolytes ? "\(first) \(saltAdvice)" : first
    }

    private var saltAdvice: String {
        String(localized: "Pinch of salt & water if you feel flat. Skip extra salt with blood pressure, kidney or heart problems.")
    }

    @ViewBuilder
    private func waiting(_ next: FastWindow, _ snapshot: EmberSnapshot) -> some View {
        let now = snapshot.now
        let toStart = next.start.timeIntervalSince(now)
        let far = toStart > 36 * 3600

        if case .jewish = mode,
           let fast = ReligiousTimes.jewishFast(for: next, settings: model.religious) {
            ReligiousEveContent(fast: fast, window: next, snapshot: snapshot)
            if snapshot.isFasting { keys(snapshot) }
            undoLink
        } else if far {
            let days = ReligiousTimes.daysUntil(next.start, model.religious, now: now)
            let caption = mode == .ramadan
                ? String(localized: "days until Ramadan fasting")
                : String(localized: "days until your window")
            ReligiousPixelWindow(frames: mode == .ramadan ? SpriteData.crescentLantern : SpriteData.sunset)
            countdown("\(days)", caption: caption, spoken: "\(days) \(caption)")
            ReligiousNote(String(localized: "Starts \(ReligiousTimes.day(next.start, model.religious)) at \(ReligiousTimes.time(next.start, model.religious))."), centered: true)
            if snapshot.isFasting { keys(snapshot) }
            undoLink
        } else {
            let caption = mode == .ramadan
                ? String(localized: "until suhoor ends")
                : String(localized: "until your window starts")
            // The window that just passed, when it was within the last day.
            let last = snapshot.religious?.latest.flatMap { now.timeIntervalSince($0.end) < 86400 ? $0 : nil }
            ReligiousSunTrack(sky: .at(now, place: model.religious.place))
            times(left: last.map { (endLabel, $0.end) }, right: (startLabel(next), next.start)) { EmptyView() }
            countdown(ReligiousTimes.countdown(to: next.start, now: now), caption: caption,
                      spoken: "\(ReligiousTimes.spokenCountdown(to: next.start, now: now)) \(caption)")
            keys(snapshot)
            undoLink
            if mode == .ramadan && snapshot.allowsDrinkPrompts && !snapshot.isFasting {
                beforeDawn(next, toStart: toStart, snapshot: snapshot)
            }
        }
    }

    @ViewBuilder
    private func beforeDawn(_ next: FastWindow, toStart: TimeInterval, snapshot: EmberSnapshot) -> some View {
        if toStart <= 3600 {
            ReligiousCard(title: String(localized: "Last sips"), icon: SpriteData.sunrise,
                          text: String(localized: "Finish eating and drinking by \(ReligiousTimes.time(next.start, model.religious)), when the fast begins."))
        } else {
            let water = String(localized: "Sip water through the evening.")
            ReligiousCard(title: String(localized: "Before dawn"),
                          text: snapshot.settings.electrolytes ? "\(water) \(saltAdvice)" : water)
        }
    }

    // MARK: - Pieces

    private var placeName: String { model.religious.place?.name ?? String(localized: "Set times") }

    private var endLabel: String {
        switch mode {
        case .ramadan: return String(localized: "SUNSET")
        case .jewish: return String(localized: "NIGHTFALL")
        case .custom: return String(localized: "END")
        }
    }

    private func startLabel(_ window: FastWindow) -> String {
        switch mode {
        case .ramadan: return String(localized: "DAWN")
        case .custom: return String(localized: "START")
        case .jewish:
            let fast = ReligiousTimes.jewishFast(for: window, settings: model.religious)
            return fast?.isMajor == true ? String(localized: "SUNSET") : String(localized: "DAWN")
        }
    }

    private var untilEnd: String {
        switch mode {
        case .ramadan: return String(localized: "until iftar")
        case .jewish: return String(localized: "until nightfall")
        case .custom: return String(localized: "until your window ends")
        }
    }

    private func subtitle(_ window: FastWindow) -> String {
        if case .jewish = mode, let fast = ReligiousTimes.jewishFast(for: window, settings: model.religious) {
            if fast == .tishaBeAv { return String(localized: "Quiet day") }
            if !fast.isMajor { return String(localized: "Minor fast") }
        }
        return placeName
    }

    private var art: [[String]] {
        switch mode {
        case .ramadan: return SpriteData.crescentLantern
        case .jewish: return SpriteData.twoCandles
        case .custom: return SpriteData.sunset
        }
    }

    private func sky(_ snapshot: EmberSnapshot) -> some View {
        ReligiousSunTrack(sky: .at(snapshot.now, place: model.religious.place))
            .overlay(alignment: .bottomTrailing) {
                if case .jewish = mode {
                    ReligiousSprite(frames: SpriteData.twoCandles)
                        .frame(width: 48, height: 48)
                        .padding(4)
                        .background(Theme.glass, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color(light: 0xD6CBB8, dark: 0x332E2B), lineWidth: 3))
                        .padding(10)
                        .accessibilityHidden(true)
                }
            }
    }

    private func chip(_ snapshot: EmberSnapshot) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(snapshot.isFasting ? Theme.ember : .clear)
                .overlay(Rectangle().strokeBorder(snapshot.isFasting ? Theme.ember : Theme.muted, lineWidth: 1.5))
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Text(snapshot.isFasting ? String(localized: "FASTING") : String(localized: "EATING"))
                .font(.emberPixel(12, relativeTo: .caption))
                .tracking(0.5)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .religiousCard(radius: 6)
        .accessibilityElement(children: .combine)
    }

    private func times<Middle: View>(left: (String, Date)?, right: (String, Date),
                                     @ViewBuilder middle: () -> Middle) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if let left { time(left.0, left.1, alignment: .leading) }
            Spacer(minLength: 0)
            middle()
            Spacer(minLength: 0)
            time(right.0, right.1, alignment: .trailing)
        }
    }

    private func time(_ label: String, _ date: Date, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            ReligiousLabel(label)
            Text(ReligiousTimes.time(date, model.religious))
                .font(.emberDisplay(30, relativeTo: .title))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .combine)
    }

    private func countdown(_ value: String, caption: String, spoken: String) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.emberDisplay(96))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            Text(caption)
                .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spoken))
    }

    /// A dry fast shows no stage name or stage sprite.
    private func stageRow(_ snapshot: EmberSnapshot) -> some View {
        let frames: [[String]]
        let name: String
        let line: String
        if !snapshot.isFasting {
            frames = art
            name = String(localized: "YOU ATE")
            line = String(localized: "You ended today's fast.")
        } else if !snapshot.isDry, let phase = snapshot.phase {
            frames = SpriteKind(phase).frames
            name = phase.title
            line = "\(ReligiousTimes.duration(hours: snapshot.elapsedHours)). \(phase.subtitle)."
        } else {
            frames = art
            name = snapshot.title
            line = String(localized: "\(sinceText(snapshot)) No drink reminders.")
        }
        return HStack(spacing: 12) {
            ReligiousSprite(frames: frames)
                .frame(width: 56, height: 56)
                .padding(4)
                .background(Theme.glass, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.emberPixel(20, bold: true, relativeTo: .title3))
                    .foregroundStyle(Theme.emberText)
                Text(line)
                    .font(.emberText(14, relativeTo: .callout))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    /// "9h 00m since dawn."
    private func sinceText(_ snapshot: EmberSnapshot) -> String {
        let duration = ReligiousTimes.duration(hours: snapshot.elapsedHours)
        // A timer started by hand, not at the window's own start.
        guard let open = snapshot.religious?.open, open.start == snapshot.start else {
            return String(localized: "\(duration) since your last meal.")
        }
        switch mode {
        case .ramadan:
            return String(localized: "\(duration) since dawn.")
        case .jewish:
            let fast = ReligiousTimes.jewishFast(for: open, settings: model.religious)
            return fast?.isMajor == true
                ? String(localized: "\(duration) since sunset.")
                : String(localized: "\(duration) since dawn.")
        case .custom:
            return String(localized: "\(duration) since your window began.")
        }
    }

    private func keys(_ snapshot: EmberSnapshot) -> some View {
        ReligiousKeys(isFasting: snapshot.isFasting, asksFirst: snapshot.requiresEndConfirmation,
                      ate: { iAte() }, notEating: { notEating() })
    }

    @ViewBuilder
    private var undoLink: some View {
        // As on home, a long fast ended by a hold has no Undo.
        if let ended = model.lastEnded, !EndGuard.requiresConfirmation(elapsedHours: ended.elapsedHours) {
            Button { model.undoEnd() } label: { ReligiousLinkLabel(String(localized: "Undo")) }
        }
    }

    private var unwellLink: some View {
        Button { unwell = true } label: {
            ReligiousLinkLabel(String(localized: "Feeling unwell? When to stop"))
        }
    }
}

// MARK: - Sheets

/// Hold to end a fast of 24 hours or more.
struct ReligiousLongEndSheet: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let snapshot = model.snapshot(at: .now)
        ScrollView {
            VStack(spacing: 12) {
                Text(EmberText.endLongTitle)
                    .font(.emberDisplay(30, relativeTo: .title))
                    .accessibilityAddTraits(.isHeader)
                // No food or drink suggestions while a dry window is still open.
                Text(EmberText.endLongBody(hours: Int(snapshot.guardElapsedHours),
                                           isDry: snapshot.isDry && snapshot.religious?.current != nil))
                    .font(.emberText(16, relativeTo: .body))
                HoldToConfirmButton(title: String(localized: "HOLD TO END · I ATE"),
                                    accessibilityTitle: String(localized: "End fast, I ate")) {
                    Haptics.flip(on: false)
                    model.confirmEndFast()
                    dismiss()
                }
                Text("Press and hold. Letting go early cancels.")
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.muted)
                ReligiousButton(title: String(localized: "GO BACK"), isPrimary: false) { dismiss() }
            }
            .multilineTextAlignment(.center)
            .padding(20)
            .padding(.top, 8)
        }
        .foregroundStyle(Theme.ink)
        .presentationBackground(Theme.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// When to break a fast, with help one tap away.
struct ReligiousUnwellSheet: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        let snapshot = model.snapshot(at: .now)
        ScrollView {
            VStack(spacing: 12) {
                Text("STOP AND GET HELP")
                    .font(.emberDisplay(36, relativeTo: .title))
                    .foregroundStyle(Theme.danger)
                    .accessibilityAddTraits(.isHeader)
                ReligiousCard(title: String(localized: "Break your fast now if you"), isWarning: true,
                              text: String(localized: "Feel faint or confused, have chest pain or a racing heart, or feel severe weakness. Call for help."))
                    .multilineTextAlignment(.leading)
                Text("Health comes before the fast. Your community can advise you afterwards.")
                    .font(.emberText(16, relativeTo: .body))
                if snapshot.requiresEndConfirmation {
                    HoldToConfirmButton(title: String(localized: "HOLD TO END · I ATE"),
                                        accessibilityTitle: String(localized: "End fast, I ate")) {
                        Haptics.flip(on: false)
                        model.confirmEndFast()
                        dismiss()
                    }
                } else if snapshot.isFasting {
                    ReligiousButton(title: String(localized: "END THE FAST")) {
                        Haptics.flip(on: false)
                        model.setFasting(false)
                        dismiss()
                    }
                }
                ReligiousButton(title: String(localized: "CALL FOR HELP"), isPrimary: false) {
                    if let url = URL(string: "tel://\(Self.emergencyNumber)") { openURL(url) }
                }
                .accessibilityHint(Text("Calls \(Self.emergencyNumber)"))
                ReligiousButton(title: String(localized: "I FEEL OKAY"), isPrimary: false) { dismiss() }
            }
            .multilineTextAlignment(.center)
            .padding(20)
            .padding(.top, 8)
        }
        .foregroundStyle(Theme.ink)
        .presentationBackground(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    /// The emergency number where the phone is set up. 112 is understood by mobile networks
    /// in most other places.
    private static var emergencyNumber: String {
        switch Locale.current.region?.identifier {
        case "US", "CA", "MX": return "911"
        case "GB": return "999"
        case "AU": return "000"
        case "NZ": return "111"
        case "IL": return "101"
        default: return "112"
        }
    }
}
