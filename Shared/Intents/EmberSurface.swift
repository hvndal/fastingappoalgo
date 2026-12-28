import SwiftUI

/// Where a status colour comes from. Codable so the Live Activity can carry it.
enum SurfaceTint: Codable, Hashable {
    case muted, ember, dry, danger
    case stage(Int)

    var color: Color {
        switch self {
        case .muted: return Theme.muted
        case .ember: return Theme.ember
        case .dry: return Color(light: 0x6568AD, dark: 0xC9CCD6)
        case .danger: return Theme.danger
        case .stage(let raw): return Theme.color(for: FastingPhase(rawValue: raw) ?? .fed)
        }
    }

    /// For the always-dark Dynamic Island.
    var onBlack: Color {
        switch self {
        case .muted: return Color(hex: 0xA99E92)
        case .ember: return Theme.ember
        case .dry: return Color(hex: 0xC9CCD6)
        case .danger: return Theme.askRed
        case .stage(let raw): return Theme.trailColor(for: FastingPhase(rawValue: raw) ?? .fed)
        }
    }
}

/// What every surface outside the app (widgets, Live Activity, control, Siri) shows at one
/// moment, so they all follow the same rules: no progress toward 24 hours or beyond, no stage
/// names or drink prompts in a dry fast, and "confirm locally" beside every computed time.
struct EmberSurface {
    enum State: Equatable {
        /// No fast running.
        case eating
        /// No fast running, and a religious or custom window begins within twelve hours.
        case upcoming
        /// Inside a window: counting down to its end.
        case countdown
        /// An ordinary fast with its estimated stage.
        case stage
        /// A dry fast with no window end to count to.
        case dry
        /// A window fast whose window is over, before "I ate".
        case windowOver
        /// Past the point where the app says to stop.
        case warning
        /// A style that includes food, so stages do not apply.
        case info
    }

    /// How long ahead of a window the surfaces start counting down to it.
    static let upcomingLead: TimeInterval = 12 * 3600

    let snapshot: EmberSnapshot
    let state: State
    /// The pixel art to draw, already blended toward the next stage.
    let art: [String]
    let eyebrow: String
    let line: String
    /// The next stage or a caution. Nil when there is nothing more to say.
    let note: String?
    let tint: SurfaceTint
    /// 0 to 1, or nil for no meter. Never a measure of progress toward 24 hours or beyond.
    let meter: Double?
    /// The window counted down to, or the upcoming one.
    let window: FastWindow?
    /// Set whenever a computed religious time is on show.
    let confirm: String?

    var exemptions: String? { confirm == nil ? nil : EmberText.exemptions }
    var green: Bool { snapshot.settings.greenScreen }
    var mode: ReligiousMode? { ReligiousMode(presetID: snapshot.preset.id) }
    var placeName: String? { snapshot.religiousSettings.place?.name }

    /// What the countdown runs to.
    var until: Date? {
        switch state {
        case .countdown: return window?.end
        case .upcoming: return window?.start
        default: return nil
        }
    }

    init(_ snapshot: EmberSnapshot) {
        self.snapshot = snapshot
        let mode = ReligiousMode(presetID: snapshot.preset.id)
        let religious = snapshot.religious
        let now = snapshot.now
        let elapsed = snapshot.elapsedHours
        let phase = snapshot.phase ?? .fed
        let isLong = snapshot.isFasting && EndGuard.requiresConfirmation(elapsedHours: elapsed)
        let isDry = snapshot.isDry

        let inside = snapshot.isFasting ? religious?.current : nil
        var ahead: FastWindow?
        if !snapshot.isFasting && religious?.current == nil, let next = religious?.next,
           next.start.timeIntervalSince(now) <= Self.upcomingLead {
            ahead = next
        }

        let state: State
        if snapshot.warning != nil {
            state = .warning
        } else if inside != nil {
            state = .countdown
        } else if !snapshot.isFasting {
            state = ahead == nil ? .eating : .upcoming
        } else if snapshot.preset.isInfoOnly {
            state = .info
        } else if let open = religious?.open, open.end <= now {
            state = .windowOver
        } else if isDry {
            state = .dry
        } else {
            state = .stage
        }
        self.state = state
        let window = state == .countdown ? inside : state == .upcoming ? ahead : nil
        self.window = window

        var needsPlace = false
        if mode == .custom {
            let custom = snapshot.religiousSettings.custom
            needsPlace = custom.start.needsPlace || custom.end.needsPlace
        }
        // A custom window with clock times and water allowed is no religious time.
        let computed = religious != nil && (mode != .custom || isDry || needsPlace)
        confirm = computed && state != .eating && state != .stage && state != .info
            ? Self.confirmLine(mode) : nil

        let zone = Self.timeZone(for: snapshot)
        func at(_ date: Date) -> String { Self.clock(date, in: zone) }
        let place = snapshot.religiousSettings.place?.name
        func located(_ text: String) -> String {
            guard let place, computed else { return text }
            return "\(text) · \(place)"
        }

        let stageArt = SpriteKind(snapshot.phase)
            .frame(0, morph: Morph.progress(elapsedHours: elapsed, heavyCarbs: snapshot.heavyCarbs))
        let isJewish: Bool
        if case .jewish? = mode { isJewish = true } else { isJewish = false }
        let dryArt = isJewish ? SpriteData.twoCandles[0] : SpriteData.crescentLantern[0]

        switch state {
        case .eating:
            art = SpriteData.idle[0]
            eyebrow = String(localized: "NOT FASTING")
            line = mode != nil && religious == nil && snapshot.religiousSettings.place == nil
                ? String(localized: "Pick a city in the app")
                : String(localized: "Tap Not eating to start")
            note = String(localized: "Timer is paused")
            tint = .muted
            meter = 0

        case .upcoming:
            let start = ahead.map { at($0.start) } ?? ""
            switch mode {
            case .ramadan?:
                art = SpriteData.sunrise[0]
                eyebrow = String(localized: "SUHOOR LEFT")
                line = located(String(localized: "Dawn \(start)"))
            case .jewish?:
                art = SpriteData.twoCandles[0]
                eyebrow = String(localized: "TO THE FAST")
                line = located(String(localized: "Begins \(start)"))
            case .custom?, nil:
                art = isDry ? SpriteData.crescentLantern[0] : SpriteData.sunrise[0]
                eyebrow = String(localized: "WINDOW IN")
                line = located(String(localized: "Starts \(start)"))
            }
            note = nil
            tint = .ember
            meter = nil

        case .countdown:
            let end = inside.map { at($0.end) } ?? ""
            art = isDry ? dryArt : stageArt
            switch mode {
            case .ramadan?:
                eyebrow = String(localized: "TO IFTAR")
                line = located(String(localized: "Sunset \(end)"))
            case .jewish?:
                eyebrow = String(localized: "TO NIGHTFALL")
                line = located(String(localized: "Nightfall \(end)"))
            case .custom?, nil:
                eyebrow = String(localized: "WINDOW ENDS IN")
                line = located(String(localized: "Ends \(end)"))
            }
            note = isLong ? String(localized: "Past 24h · check with a doctor") : nil
            tint = .ember
            // A window of 24 hours or more gets a clock to its end, never a meter.
            meter = inside.flatMap { window -> Double? in
                let length = window.end.timeIntervalSince(window.start)
                guard length > 0, !EndGuard.requiresConfirmation(elapsedHours: length / 3600) else { return nil }
                return min(1, max(0, now.timeIntervalSince(window.start) / length))
            }

        case .windowOver:
            art = isDry ? dryArt : stageArt
            eyebrow = String(localized: "WINDOW ENDED")
            // With the next window close, its start matters more than the reminder.
            if let next = religious?.next, next.start.timeIntervalSince(now) <= Self.upcomingLead {
                let start = at(next.start)
                switch mode {
                case .ramadan?: line = located(String(localized: "You can eat now. Dawn \(start)"))
                case .jewish?: line = located(String(localized: "You can eat now. Next fast \(start)"))
                case .custom?, nil: line = located(String(localized: "You can eat now. Next window \(start)"))
                }
            } else {
                line = String(localized: "You can eat now. Tap I ATE when you do.")
            }
            note = isLong ? String(localized: "Past 24h · check with a doctor") : nil
            tint = isDry ? .dry : .ember
            meter = nil

        case .dry:
            art = dryArt
            eyebrow = EmberText.dryTitle
            line = EmberText.drySubtitle
            note = isLong ? String(localized: "Past 24h · check with a doctor") : nil
            tint = .dry
            meter = nil

        case .warning:
            art = SpriteData.cautionLamp[0]
            eyebrow = String(localized: "PLEASE EAT")
            line = snapshot.warning ?? ""
            note = nil
            tint = .danger
            meter = nil

        case .info:
            art = SpriteData.buddy[1]
            eyebrow = String(localized: "TIMER")
            line = snapshot.preset.name
            note = nil
            tint = .muted
            meter = nil

        case .stage:
            art = isLong && phase != .deep ? SpriteData.cautionLamp[0] : stageArt
            eyebrow = phase.title
            line = phase.subtitle
            tint = .stage(phase.rawValue)
            if isLong {
                note = String(localized: "Past 24h · check with a doctor")
                meter = 1
            } else if phase < .ketosis, let next = FastingPhase(rawValue: phase.rawValue + 1) {
                let from = PhaseEngine.startHour(of: phase, heavyCarbs: snapshot.heavyCarbs)
                let to = PhaseEngine.startHour(of: next, heavyCarbs: snapshot.heavyCarbs)
                note = String(localized: "\(Self.sentenceCase(next.title)) at \(Int(to))h")
                meter = min(1, max(0, (elapsed - from) / (to - from)))
            } else {
                // From ketosis to 24 hours nothing is named ahead and nothing fills up.
                note = nil
                meter = nil
            }
        }
    }

    /// Time left, or time since the last meal, as a clock that runs by itself.
    var liveValue: Text {
        let now = snapshot.now
        if let until, until > now {
            let from = state == .countdown ? min(window?.start ?? now, now) : now
            return Text(timerInterval: from...until, countsDown: true)
        }
        if let start = snapshot.start { return Text(start, style: .timer) }
        return Text("Eating")
    }

    /// The same value as fixed text, for Siri.
    var value: String {
        if let until { return Self.short(Self.remaining(until, from: snapshot.now)) }
        return snapshot.isFasting ? snapshot.elapsedText : String(localized: "Eating")
    }

    // MARK: Wording and formatting

    static func confirmLine(_ mode: ReligiousMode?) -> String {
        switch mode {
        case .ramadan?: return String(localized: "Calculated estimate. Confirm with your mosque.")
        case .jewish?: return String(localized: "Calculated estimate. Confirm with your rabbi or community.")
        case .custom?, nil: return EmberText.confirmTimes
        }
    }

    static func timeZone(for snapshot: EmberSnapshot) -> TimeZone {
        guard ReligiousMode(presetID: snapshot.preset.id) != nil else { return .current }
        return snapshot.religiousSettings.place?.timeZone ?? .current
    }

    static func clock(_ date: Date, in zone: TimeZone = .current) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone
        return date.formatted(style)
    }

    /// Whole minutes left, rounded up.
    static func remaining(_ date: Date, from now: Date) -> TimeInterval {
        max(0, (date.timeIntervalSince(now) / 60).rounded(.up) * 60)
    }

    /// "3h 14m"
    static func short(_ interval: TimeInterval) -> String {
        let minutes = Int(interval / 60)
        return String(localized: "\(minutes / 60)h \(minutes % 60)m")
    }

    /// "3 hours, 14 minutes"
    static func spoken(_ interval: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .full
        formatter.zeroFormattingBehavior = .dropLeading
        return formatter.string(from: interval) ?? short(interval)
    }

    /// "FAT BURN" becomes "Fat burn".
    static func sentenceCase(_ title: String) -> String {
        let lower = title.localizedLowercase
        return lower.prefix(1).localizedUppercase + lower.dropFirst()
    }
}
