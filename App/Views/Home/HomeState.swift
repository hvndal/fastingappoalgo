import SwiftUI

/// Everything the home screen says about one moment. Dry fasts get no stage name, stage art,
/// drink, water or salt wording, and nothing counts toward 24 hours.
struct HomeState {
    let snapshot: EmberSnapshot

    var now: Date { snapshot.now }
    var isFasting: Bool { snapshot.isFasting }
    var isDry: Bool { snapshot.isDryFasting }
    /// Ending needs a hold.
    var isLong: Bool { snapshot.requiresEndConfirmation }

    /// Set while a religious or custom mode is selected, whether or not its times are known yet.
    var religiousMode: ReligiousMode? { ReligiousMode(presetID: snapshot.preset.id) }

    /// The window being counted, if the running fast is a window's.
    private var window: FastWindow? { snapshot.religious?.open }

    /// The window's end while it is still ahead.
    var countdownEnd: Date? {
        guard isDry, let window, window.contains(now) else { return nil }
        return window.end
    }

    private var city: String? { snapshot.religiousSettings.place?.name }

    /// A time at the chosen city.
    private func placeTime(_ date: Date) -> String {
        ReligiousTimes.time(date, snapshot.religiousSettings)
    }

    private func withCity(_ text: String) -> String {
        city.map { "\(text) · \($0)" } ?? text
    }

    // MARK: - Readout

    var eyebrow: String {
        guard isFasting else { return String(localized: "TIMER OFF") }
        if countdownEnd != nil {
            switch religiousMode {
            case .ramadan?: return String(localized: "UNTIL IFTAR")
            case .jewish?: return String(localized: "UNTIL NIGHTFALL")
            default: return String(localized: "UNTIL YOUR WINDOW ENDS")
            }
        }
        if window != nil {
            if case .ramadan? = religiousMode { return String(localized: "SINCE DAWN") }
            return String(localized: "SINCE IT BEGAN")
        }
        return String(localized: "SINCE LAST MEAL")
    }

    /// Time left in a dry window, otherwise time since the fast began, as H:MM.
    var numeral: String {
        guard isFasting else { return String(localized: "Eating") }
        if let end = countdownEnd { return ReligiousTimes.countdown(to: end, now: now) }
        let minutes = Int(snapshot.elapsedHours * 60)
        return String(format: "%d:%02d", minutes / 60, minutes % 60)
    }

    var spokenNumeral: String {
        guard isFasting else { return String(localized: "Eating. The timer is off.") }
        if let end = countdownEnd {
            let left = ReligiousTimes.spokenCountdown(to: end, now: now)
            return String(localized: "\(left) until your window ends")
        }
        let total = Int(snapshot.elapsedHours * 60)
        let hours = total / 60, minutes = total % 60
        let time = minutes == 0 ? String(localized: "\(hours) hours")
            : String(localized: "\(hours) hours \(minutes) minutes")
        if window != nil { return String(localized: "\(time) since your window began") }
        return String(localized: "\(time) since your last meal")
    }

    /// The line under the big time.
    var sinceText: String {
        guard let start = snapshot.start else {
            // No food wording inside a dry window that was ended early.
            return snapshot.allowsDrinkPrompts ? String(localized: "Enjoy your meal.")
                : String(localized: "Your fast has ended.")
        }
        if isDry, let window {
            let end = placeTime(window.end)
            let over = !window.contains(now)
            switch religiousMode {
            case .ramadan?:
                return withCity(over ? String(localized: "Sunset was \(end)") : String(localized: "Sunset \(end)"))
            case .jewish?:
                return withCity(over ? String(localized: "Nightfall was \(end)")
                                : String(localized: "Nightfall \(end)"))
            default:
                return withCity(over ? String(localized: "Ended \(end)") : String(localized: "Ends \(end)"))
            }
        }
        var time = window != nil ? placeTime(start) : start.formatted(date: .omitted, time: .shortened)
        // A window's times, and so its day, are those of the chosen place.
        var calendar = Calendar.current
        if window != nil { calendar.timeZone = ReligiousTimes.zone(snapshot.religiousSettings) }
        if !calendar.isDate(start, inSameDayAs: now) {
            var day = Date.FormatStyle.dateTime.weekday(.abbreviated)
            day.timeZone = calendar.timeZone
            time += " " + start.formatted(day)
        }
        return String(localized: "since \(time)")
    }

    /// The start can be edited only when it is the user's own timer.
    var canEdit: Bool { isFasting && window == nil }

    /// Religious modes link to their city and times.
    var showsTimesLink: Bool { religiousMode != nil }

    // MARK: - Status

    struct Chip {
        let swatch: Color
        let name: String
        let detail: String
        let spoken: String
    }

    var chip: Chip {
        guard let phase = snapshot.phase else {
            return Chip(swatch: Theme.color(for: .fed), name: String(localized: "REST POINT"),
                        detail: String(localized: "EATING"),
                        spoken: String(localized: "Rest point, eating"))
        }
        if isDry {
            return Chip(swatch: Color(hex: 0x6568AD), name: EmberText.dryTitle,
                        detail: String(localized: "NO WATER"),
                        spoken: String(localized: "Dry fast, no water"))
        }
        let from = Int(PhaseEngine.startHour(of: phase, heavyCarbs: snapshot.heavyCarbs))
        let name = phase.title.localizedCapitalized
        guard let next = FastingPhase(rawValue: phase.rawValue + 1) else {
            return Chip(swatch: Theme.color(for: phase), name: phase.title,
                        detail: String(localized: "\(from)H+"),
                        spoken: String(localized: "\(name), \(from) hours and over, estimate"))
        }
        let to = Int(PhaseEngine.startHour(of: next, heavyCarbs: snapshot.heavyCarbs))
        return Chip(swatch: Theme.color(for: phase), name: phase.title,
                    detail: String(localized: "\(from)-\(to)H"),
                    spoken: String(localized: "\(name), \(from) to \(to) hours, estimate"))
    }

    struct Caution {
        let header: String
        let body: String
    }

    /// Replaces the chip and the stage line from 24 hours, or from 30 hours without water.
    var caution: Caution? {
        guard isFasting else { return nil }
        if isDry {
            return snapshot.warning.map {
                Caution(header: String(localized: "DRY FAST · CAUTION · 30H+"), body: $0)
            }
        }
        guard EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours) else { return nil }
        // A carb-heavy meal can leave the estimate short of DEEP for a few hours after 24.
        let header = snapshot.phase == .deep ? String(localized: "DEEP · CAUTION · 24H+")
            : String(localized: "CAUTION · 24H+")
        return Caution(header: header, body: snapshot.warning ?? EmberText.longFastWarning)
    }

    var stageLine: String? {
        guard isFasting else { return idleLine }
        if isDry {
            let hours = Int(snapshot.elapsedHours)
            if let window {
                if !window.contains(now) { return String(localized: "Your window has ended.") }
                if case .ramadan? = religiousMode {
                    return String(localized: "\(hours)h since dawn. No drink reminders.")
                }
                return String(localized: "\(hours)h since it began. No drink reminders.")
            }
            return String(localized: "\(hours)h so far. No drink reminders.")
        }
        switch snapshot.phase {
        case .fed?: return String(localized: "Digesting your meal")
        case .settling?: return String(localized: "Running on stores")
        case .fatBurn?: return String(localized: "Shifting toward stored fuel")
        case .ketosis?: return String(localized: "Ketones usually rising")
        case .deep?, nil: return nil
        }
    }

    private var idleLine: String {
        guard religiousMode != nil else { return String(localized: "The trail starts when you stop eating.") }
        if let next = snapshot.religious?.next {
            let day = ReligiousTimes.daysUntil(next.start, snapshot.religiousSettings, now: now) == 0
                ? "" : ReligiousTimes.day(next.start, snapshot.religiousSettings, now: now) + " "
            return withCity(String(localized: "Next: \(day)\(placeTime(next.start))"))
        }
        if snapshot.religious == nil {
            // With a city set there are places too far north or south for some times.
            return snapshot.religiousSettings.place == nil
                ? String(localized: "Add your city to see the times.")
                : String(localized: "Sun times could not be worked out here.")
        }
        return String(localized: "The trail starts when you stop eating.")
    }

    // MARK: - Path switch

    var station: SpriteKind { .station(for: snapshot) }

    var morph: Double {
        isFasting ? Morph.progress(elapsedHours: snapshot.elapsedHours, heavyCarbs: snapshot.heavyCarbs) : 0
    }

    /// Faces: 0 full, 1 calm, 2 busy, 4 sleepy. Never the sparkle.
    var emberFace: Int {
        guard let phase = snapshot.phase else { return 0 }
        if isDry { return 1 }
        if isLong { return 4 }
        switch phase {
        case .fed: return 0
        case .settling, .ketosis: return 1
        case .fatBurn: return 2
        case .deep: return 4
        }
    }

    // MARK: - Trail

    var trail: HomeTrail {
        guard let start = snapshot.start else { return .idle }
        guard isDry else { return .food(elapsedHours: snapshot.elapsedHours, heavyCarbs: snapshot.heavyCarbs) }
        guard let window else {
            let time = start.formatted(date: .omitted, time: .shortened)
            return .dry(startLabel: String(localized: "START \(time)"), endLabel: nil, progress: nil)
        }
        let time = placeTime(window.start)
        let startLabel: String
        switch religiousMode {
        case .ramadan?: startLabel = String(localized: "DAWN \(time)")
        default: startLabel = String(localized: "START \(time)")
        }
        // A window of 24 hours or more gets no end marker and no place along the way.
        guard window.allowsProgress else {
            return .dry(startLabel: startLabel, endLabel: nil, progress: nil)
        }
        let length = window.end.timeIntervalSince(window.start)
        return .dry(startLabel: startLabel, endLabel: placeTime(window.end),
                    progress: length > 0 ? now.timeIntervalSince(window.start) / length : 1)
    }

    // MARK: - Footer

    /// Religious modes show computed times, so they always carry the local-confirmation note.
    var caption: String {
        guard snapshot.preset.group == .religious else { return EmberText.caption }
        // Two lines, so it clears the home indicator under the link.
        return String(localized: "Confirm with your mosque, rabbi or community. Many traditions exempt the ill, pregnant or nursing. Not medical advice.")
    }

    var captionIsLong: Bool { snapshot.preset.group == .religious }

    /// When something on screen next changes on a whole minute: the minutes are counted from
    /// the fast's start, or down to the window's end.
    var minuteAnchor: Date {
        let anchor = countdownEnd ?? snapshot.start ?? Date(timeIntervalSinceReferenceDate: 0)
        let past = (anchor.timeIntervalSince(now) / 60).rounded(.up)
        return anchor.addingTimeInterval(-60 * max(0, past))
    }
}
