import Foundation

public enum PrayerMethod: String, CaseIterable, Codable, Sendable {
    case muslimWorldLeague, isna, ummAlQura, egyptian, karachi

    /// How far the sun is below the horizon at Fajr.
    public var fajrDepression: Double {
        switch self {
        case .muslimWorldLeague, .karachi: return 18
        case .isna: return 15
        case .ummAlQura: return 18.5
        case .egyptian: return 19.5
        }
    }
}

public enum JewishFast: String, CaseIterable, Codable, Sendable {
    case gedaliah, yomKippur, tenthOfTevet, esther, seventeenthOfTammuz, tishaBeAv

    /// Major fasts run from sunset to nightfall the next day; minor ones from dawn.
    public var isMajor: Bool { self == .yomKippur || self == .tishaBeAv }

    /// Month numbering of Foundation's Hebrew calendar (Tishrei = 1, Adar or Adar II = 7).
    var monthDay: (month: Int, day: Int) {
        switch self {
        case .gedaliah: return (1, 3)
        case .yomKippur: return (1, 10)
        case .tenthOfTevet: return (4, 10)
        case .esther: return (7, 13)
        case .seventeenthOfTammuz: return (11, 17)
        case .tishaBeAv: return (12, 9)
        }
    }
}

public struct FastWindow: Equatable, Sendable {
    public let start: Date
    public let end: Date

    public init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    public func contains(_ date: Date) -> Bool { date >= start && date < end }

    /// Whether progress through the window may be drawn. Never for one of 24 hours or more,
    /// such as Yom Kippur: nothing measures the way to 24 hours.
    public var allowsProgress: Bool {
        !EndGuard.requiresConfirmation(elapsedHours: end.timeIntervalSince(start) / 3600)
    }
}

/// Dates and times are calculated estimates; the app always says to confirm them locally.
public enum ReligiousCalendar {
    static let jewishDawnDepression = 16.1
    static let nightfallDepression = 8.5

    private static func gregorian(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    /// The daytime a fast is observed, as noon on that civil day, including Sabbath moves.
    public static func nextDay(of fast: JewishFast, onOrAfter date: Date, timeZone: TimeZone) -> Date? {
        var hebrew = Calendar(identifier: .hebrew)
        hebrew.timeZone = timeZone
        let civil = gregorian(timeZone)
        let today = civil.startOfDay(for: date)
        let year = hebrew.component(.year, from: date)
        for candidate in (year - 1)...(year + 2) {
            let target = fast.monthDay
            guard var day = hebrew.date(from: DateComponents(year: candidate, month: target.month,
                                                             day: target.day, hour: 12)) else { continue }
            // Saturday is weekday 7. Yom Kippur is never moved; Esther moves back to Thursday.
            if civil.component(.weekday, from: day) == 7 && fast != .yomKippur {
                day = civil.date(byAdding: .day, value: fast == .esther ? -2 : 1, to: day) ?? day
            }
            if day >= today { return day }
        }
        return nil
    }

    public static func window(of fast: JewishFast, day: Date, at place: Coordinate,
                              timeZone: TimeZone) -> FastWindow? {
        let civil = gregorian(timeZone)
        let start: Date?
        if fast.isMajor {
            let eve = civil.date(byAdding: .day, value: -1, to: day) ?? day
            start = Solar.time(on: eve, at: place, zenith: Solar.horizonZenith, edge: .setting, calendar: civil)
        } else {
            start = dawn(on: day, at: place, depression: jewishDawnDepression, calendar: civil)
        }
        let end = Solar.time(on: day, at: place, zenith: 90 + nightfallDepression, edge: .setting, calendar: civil)
        guard let start, let end else { return nil }
        return FastWindow(start: start, end: end)
    }

    /// Far from the equator the summer sky never gets dark enough for dawn to be defined.
    /// The common "one seventh of the night before sunrise" rule is used there instead.
    static func dawn(on day: Date, at place: Coordinate, depression: Double, calendar: Calendar) -> Date? {
        if let dawn = Solar.time(on: day, at: place, zenith: 90 + depression, edge: .rising, calendar: calendar) {
            return dawn
        }
        let eve = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        guard let sunrise = Solar.time(on: day, at: place, zenith: Solar.horizonZenith,
                                       edge: .rising, calendar: calendar),
              let sunset = Solar.time(on: eve, at: place, zenith: Solar.horizonZenith,
                                      edge: .setting, calendar: calendar)
        else { return nil }
        return sunrise.addingTimeInterval(-sunrise.timeIntervalSince(sunset) / 7)
    }

    public static func isRamadan(_ date: Date, timeZone: TimeZone) -> Bool {
        var islamic = Calendar(identifier: .islamicUmmAlQura)
        islamic.timeZone = timeZone
        return islamic.component(.month, from: date) == 9
    }

    /// Dawn to sunset on the civil day containing `date`.
    public static func ramadanWindow(on date: Date, at place: Coordinate, method: PrayerMethod,
                                     timeZone: TimeZone) -> FastWindow? {
        let civil = gregorian(timeZone)
        guard let dawn = dawn(on: date, at: place, depression: method.fajrDepression, calendar: civil),
              let sunset = Solar.time(on: date, at: place, zenith: Solar.horizonZenith,
                                      edge: .setting, calendar: civil)
        else { return nil }
        return FastWindow(start: dawn, end: sunset)
    }
}
