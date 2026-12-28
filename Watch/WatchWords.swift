import SwiftUI

/// How one moment reads and looks on the watch.
extension EmberSnapshot {
    /// The open dry window's end while its fast runs: the big number counts down to it.
    var countdownEnd: Date? {
        guard isDryFasting, let window = religious?.current, religious?.open == window else { return nil }
        return window.end
    }

    var placeTimeZone: TimeZone { religiousSettings.place?.timeZone ?? .current }

    /// A clock time where the user fasts.
    func clock(_ date: Date, weekday: Bool = false) -> String {
        var style = weekday ? Date.FormatStyle().weekday(.abbreviated).hour().minute()
            : Date.FormatStyle(date: .omitted, time: .shortened)
        // A weekday alone would read as this week.
        if weekday && date.timeIntervalSince(now) > 6 * 86400 { style = style.month(.abbreviated).day() }
        style.timeZone = placeTimeZone
        return date.formatted(style)
    }

    /// "Eating", the time since the last meal, or the time left in a dry window.
    var watchNumber: String {
        guard isFasting else { return String(localized: "Eating") }
        let minutes: Int
        if let countdownEnd {
            minutes = Int((max(0, countdownEnd.timeIntervalSince(now)) / 60).rounded(.up))
        } else {
            minutes = Int(elapsedHours * 60)
        }
        return String(format: "%d:%02d", minutes / 60, minutes % 60)
    }

    var watchNumberSpoken: String {
        guard isFasting else { return String(localized: "Eating") }
        if let countdownEnd {
            let minutes = Int((max(0, countdownEnd.timeIntervalSince(now)) / 60).rounded(.up))
            return String(localized: "\(minutes / 60) hours \(minutes % 60) minutes until \(clock(countdownEnd))")
        }
        let minutes = Int(elapsedHours * 60)
        return String(localized: "\(minutes / 60) hours \(minutes % 60) minutes since your last meal")
    }

    /// The line under the number: a swatch colour, if any, and a few words.
    var watchLabel: (swatch: Color?, text: String) {
        let dry = Color(hex: 0x6568AD)
        guard isFasting else { return (nil, String(localized: "NOT FASTING")) }
        if let countdownEnd {
            let end = clock(countdownEnd)
            switch religious?.mode {
            case .ramadan?: return (dry, String(localized: "TO IFTAR · \(end)"))
            case .jewish?: return (dry, String(localized: "TO NIGHTFALL · \(end)"))
            default: return (dry, String(localized: "UNTIL \(end)"))
            }
        }
        if isDry {
            if religious?.open != nil && religious?.current == nil {
                return (dry, String(localized: "WINDOW ENDED"))
            }
            return (dry, String(localized: "DRY FAST · NO WATER"))
        }
        // Food days have no stages to name.
        if preset.isInfoOnly { return (nil, preset.name.uppercased()) }
        if requiresEndConfirmation { return (Theme.askRed, String(localized: "CAUTION · 24H+")) }
        return (phase.map(Theme.trailColor(for:)), title)
    }

    /// One plain sentence about the stage, shown below the home screen.
    var watchStageLine: String? {
        guard isFasting, !isDry, !preset.isInfoOnly, !requiresEndConfirmation, let phase else { return nil }
        switch phase {
        case .fed: return String(localized: "Digesting your meal")
        case .settling: return String(localized: "Running on stores")
        case .fatBurn: return String(localized: "Shifting toward stored fuel")
        case .ketosis: return String(localized: "Ketones usually rising")
        // Only reached past 24 hours, where the warning takes this line's place.
        case .deep: return nil
        }
    }

    // MARK: - Pixel art

    /// Ember's face: full while eating, never sparkling, calm in a dry fast.
    var emberFace: Int {
        guard isFasting, let phase else { return 0 }
        if isDry { return 1 }
        switch phase {
        case .fed: return 0
        case .settling: return 1
        case .fatBurn: return 2
        case .ketosis: return 1
        case .deep: return 4
        }
    }

    /// What stands at the "Not eating" end.
    var stationKind: SpriteKind {
        isFasting && preset.isInfoOnly ? .idle : SpriteKind.station(for: self)
    }

    /// Candles for a Jewish fast day; other dry fasts keep the lantern.
    var showsCandles: Bool {
        guard isDryFasting, case .jewish? = religious?.mode else { return false }
        return true
    }

    var stationMorph: Double {
        Morph.progress(elapsedHours: elapsedHours, heavyCarbs: heavyCarbs)
    }

    /// The first frame of what stands at the "Not eating" end, for still pictures.
    var stationRows: [String] {
        showsCandles ? SpriteData.twoCandles[0]
            : stationKind.frame(0, morph: isFasting ? stationMorph : 0)
    }
}
