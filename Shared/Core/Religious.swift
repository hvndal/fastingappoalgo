import Foundation

/// A town or the device's own position, for working out sun times offline.
public struct Place: Codable, Equatable, Sendable {
    public var name: String
    /// ISO 3166 code, for showing the country in the user's language.
    public var regionCode: String?
    public var coordinate: Coordinate
    /// Nil follows the device's time zone, as for a position read from the device.
    public var timeZoneID: String?

    public init(name: String, regionCode: String? = nil, coordinate: Coordinate, timeZoneID: String? = nil) {
        self.name = name
        self.regionCode = regionCode
        self.coordinate = coordinate
        self.timeZoneID = timeZoneID
    }

    public var timeZone: TimeZone { timeZoneID.flatMap { TimeZone(identifier: $0) } ?? .current }
}

/// The religious modes that have computed windows, keyed by preset ID.
public enum ReligiousMode: Equatable, Sendable {
    case ramadan
    /// Nil follows whichever Jewish fast day comes next.
    case jewish(JewishFast?)
    case custom

    public static let ramadanID = "ramadan"
    public static let yomKippurID = "yom-kippur"
    public static let jewishFastsID = "jewish-fasts"
    public static let customWindowID = "custom-window"

    public init?(presetID: String) {
        switch presetID {
        case Self.ramadanID: self = .ramadan
        case Self.yomKippurID: self = .jewish(.yomKippur)
        case Self.jewishFastsID: self = .jewish(nil)
        case Self.customWindowID: self = .custom
        default: return nil
        }
    }

    public var presetID: String {
        switch self {
        case .ramadan: return Self.ramadanID
        case .jewish(.yomKippur): return Self.yomKippurID
        case .jewish: return Self.jewishFastsID
        case .custom: return Self.customWindowID
        }
    }

    /// How long before a window starts the optional reminder is sent.
    public var startLeadMinutes: Int {
        if case .jewish = self { return 60 }
        return 45
    }
}

/// Where a custom window starts or ends.
public enum WindowAnchor: Codable, Equatable, Sendable {
    case sunrise, sunset, nightfall
    /// Minutes after local midnight.
    case time(Int)

    public var needsPlace: Bool {
        if case .time = self { return false }
        return true
    }
}

public struct CustomWindow: Codable, Equatable, Sendable {
    public var start: WindowAnchor
    public var end: WindowAnchor
    /// No food or water: turns off drink and salt reminders.
    public var isDry: Bool

    public init(start: WindowAnchor = .sunrise, end: WindowAnchor = .sunset, isDry: Bool = true) {
        self.start = start
        self.end = end
        self.isDry = isDry
    }
}

public struct ReligiousSettings: Codable, Equatable, Sendable {
    public var place: Place?
    public var method: PrayerMethod
    /// Days (-1, 0 or 1) to move the computed month, to match a local moon sighting.
    public var ramadanDayOffset: Int
    public var custom: CustomWindow
    /// Before dawn in Ramadan, or before a fast day or custom window begins.
    public var startReminder: Bool
    /// At iftar, nightfall or the end of a custom window.
    public var endReminder: Bool

    public init(place: Place? = nil, method: PrayerMethod = .muslimWorldLeague, ramadanDayOffset: Int = 0,
                custom: CustomWindow = CustomWindow(), startReminder: Bool = true, endReminder: Bool = true) {
        self.place = place
        self.method = method
        self.ramadanDayOffset = ramadanDayOffset
        self.custom = custom
        self.startReminder = startReminder
        self.endReminder = endReminder
    }
}

/// Which window matters now.
public struct ReligiousStatus: Equatable, Sendable {
    public let mode: ReligiousMode
    /// The window whose fast is being counted: running now, or over but not yet ended with "I ate".
    public let open: FastWindow?
    /// The window that contains now, even if the user ended it early.
    public let current: FastWindow?
    /// The most recent window that has started.
    public let latest: FastWindow?
    /// The first window that starts after now.
    public let next: FastWindow?
}

public enum ReligiousSchedule {
    /// How long after its end a window's fast keeps counting while "I ate" has not been tapped.
    /// Long enough to reach the 30 hour dry warning, short enough not to run for weeks.
    public static let carryHours = 12.0

    /// The furthest a window's start can move and still be the same fast.
    static let sameFastShift = 2.0 * 3600

    /// Whether a change of style, city or window that turned the open window `before` into
    /// `after` must carry the running fast on as an ordinary timer.
    ///
    /// A window that only moved a little, as with another calculation method, is still the same
    /// fast: a timer stored for it would keep counting long after the window had gone. It is
    /// carried all the same when the move would take a long fast back under 24 hours.
    public static func needsCarry(from before: FastWindow, to after: FastWindow?, now: Date) -> Bool {
        guard let after, abs(after.start.timeIntervalSince(before.start)) <= sameFastShift else { return true }
        return EndGuard.startChangeRequiresConfirmation(current: before.start, proposed: after.start, now: now)
    }

    /// Windows that end after `date`, earliest first. Empty when a place is needed and missing.
    public static func windows(_ mode: ReligiousMode, settings: ReligiousSettings,
                               endingAfter date: Date, limit: Int) -> [FastWindow] {
        guard limit > 0 else { return [] }
        switch mode {
        case .ramadan:
            guard let place = settings.place else { return [] }
            return ramadan(place: place, settings: settings, endingAfter: date, limit: limit)
        case .jewish(let fast):
            guard let place = settings.place else { return [] }
            return jewish(fast.map { [$0] } ?? JewishFast.allCases, place: place, endingAfter: date, limit: limit)
        case .custom:
            return custom(settings, endingAfter: date, limit: limit)
        }
    }

    /// Nil when there are no windows to show, for example before a city is picked.
    /// `since` is when the mode was switched on, so a window already over then does not count.
    /// `endedAt` is the last time the user said they ate.
    public static func status(_ mode: ReligiousMode, settings: ReligiousSettings, now: Date,
                              since: Date?, endedAt: Date?) -> ReligiousStatus? {
        let carry = carryHours * 3600
        let found = windows(mode, settings: settings, endingAfter: now.addingTimeInterval(-carry), limit: 6)
        guard !found.isEmpty else { return nil }
        let latest = found.last { $0.start <= now }
        let open = latest.flatMap { window -> FastWindow? in
            let ranWhileOn = since.map { window.end > $0 } ?? true
            let notEnded = endedAt.map { $0 < window.start } ?? true
            return ranWhileOn && notEnded && now < window.end.addingTimeInterval(carry) ? window : nil
        }
        return ReligiousStatus(mode: mode, open: open,
                               current: latest.flatMap { $0.contains(now) ? $0 : nil },
                               latest: latest, next: found.first { $0.start > now })
    }

    private static func gregorian(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func ramadan(place: Place, settings: ReligiousSettings,
                                endingAfter date: Date, limit: Int) -> [FastWindow] {
        let zone = place.timeZone
        let civil = gregorian(zone)
        var islamic = Calendar(identifier: .islamicUmmAlQura)
        islamic.timeZone = zone
        let shift = min(max(settings.ramadanDayOffset, -1), 1)
        let today = civil.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date

        var result: [FastWindow] = []
        var offset = -2
        while offset <= 420 && result.count < limit {
            guard let day = civil.date(byAdding: .day, value: offset, to: today),
                  let observed = civil.date(byAdding: .day, value: -shift, to: day) else { break }
            let month = islamic.component(.month, from: observed)
            if month == 9 {
                if let window = ReligiousCalendar.ramadanWindow(on: day, at: place.coordinate,
                                                                method: settings.method, timeZone: zone),
                   window.end > date {
                    result.append(window)
                }
                offset += 1
            } else {
                // Months are at least 29 days, so whole months before Ramadan can be skipped.
                let monthsAway = (9 - month + 12) % 12
                offset += max(1, (monthsAway - 1) * 29)
            }
        }
        return result
    }

    private static func jewish(_ fasts: [JewishFast], place: Place,
                               endingAfter date: Date, limit: Int) -> [FastWindow] {
        let zone = place.timeZone
        let civil = gregorian(zone)
        var result: [FastWindow] = []
        for fast in fasts {
            var from = civil.date(byAdding: .day, value: -3, to: date) ?? date
            // This year's observance and the next one.
            for _ in 0..<3 {
                guard let day = ReligiousCalendar.nextDay(of: fast, onOrAfter: from, timeZone: zone) else { break }
                if let window = ReligiousCalendar.window(of: fast, day: day, at: place.coordinate, timeZone: zone),
                   window.end > date {
                    result.append(window)
                }
                from = civil.date(byAdding: .day, value: 2, to: day) ?? day.addingTimeInterval(2 * 86400)
            }
        }
        return Array(result.sorted { $0.start < $1.start }.prefix(limit))
    }

    private static func custom(_ settings: ReligiousSettings, endingAfter date: Date,
                               limit: Int) -> [FastWindow] {
        let window = settings.custom
        let place = settings.place
        if place == nil && (window.start.needsPlace || window.end.needsPlace) { return [] }
        let calendar = gregorian(place?.timeZone ?? .current)
        let today = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date

        func moment(_ anchor: WindowAnchor, on day: Date) -> Date? {
            let zenith: Double
            var edge = Solar.Edge.setting
            switch anchor {
            case .time(let minutes):
                let clamped = min(max(minutes, 0), 24 * 60 - 1)
                return calendar.date(bySettingHour: clamped / 60, minute: clamped % 60, second: 0, of: day)
            case .sunrise:
                zenith = Solar.horizonZenith
                edge = .rising
            case .sunset:
                zenith = Solar.horizonZenith
            case .nightfall:
                zenith = 90 + ReligiousCalendar.nightfallDepression
            }
            guard let place else { return nil }
            return Solar.time(on: day, at: place.coordinate, zenith: zenith, edge: edge, calendar: calendar)
        }

        var result: [FastWindow] = []
        var offset = -2
        while offset <= limit + 2 && result.count < limit {
            defer { offset += 1 }
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let start = moment(window.start, on: day) else { continue }
            var end = moment(window.end, on: day)
            if let found = end, found <= start {
                end = calendar.date(byAdding: .day, value: 1, to: day).flatMap { moment(window.end, on: $0) }
            }
            if let end, end > start, end > date {
                result.append(FastWindow(start: start, end: end))
            }
        }
        return result
    }
}
