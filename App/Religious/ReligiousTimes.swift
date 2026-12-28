import Foundation

/// Lookups and formatting for the religious screens. All times come from the on-device rules.
enum ReligiousTimes {
    /// The fast day a window belongs to.
    static func jewishFast(for window: FastWindow, settings: ReligiousSettings) -> JewishFast? {
        JewishFast.allCases.first {
            self.window(of: $0, settings: settings, endingAfter: window.start) == window
        }
    }

    static func window(of fast: JewishFast, settings: ReligiousSettings, endingAfter date: Date) -> FastWindow? {
        ReligiousSchedule.windows(.jewish(fast), settings: settings, endingAfter: date, limit: 1).first
    }

    /// The daytime of the next observance of `fast`. One that is already over does not count.
    static func nextDay(of fast: JewishFast, settings: ReligiousSettings, now: Date) -> Date? {
        if let window = window(of: fast, settings: settings, endingAfter: now) { return window.end }
        return ReligiousCalendar.nextDay(of: fast, onOrAfter: now, timeZone: zone(settings))
    }

    static func follows(_ fast: JewishFast, selectedMode: String) -> Bool {
        selectedMode == ReligiousMode.jewishFastsID
            || (fast == .yomKippur && selectedMode == ReligiousMode.yomKippurID)
    }

    static func needsPlace(_ custom: CustomWindow) -> Bool {
        custom.start.needsPlace || custom.end.needsPlace
    }

    /// The custom window that starts today, or the next one.
    static func todaysWindow(settings: ReligiousSettings, now: Date) -> FastWindow? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone(settings)
        let windows = ReligiousSchedule.windows(.custom, settings: settings,
                                                endingAfter: calendar.startOfDay(for: now), limit: 3)
        return windows.first { calendar.isDate($0.start, inSameDayAs: now) } ?? windows.first { $0.end > now }
    }

    static func zone(_ settings: ReligiousSettings) -> TimeZone {
        settings.place?.timeZone ?? .current
    }

    static func time(_ date: Date, _ settings: ReligiousSettings) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone(settings)
        return date.formatted(style)
    }

    /// "Oct 11", with the year when it is not this year.
    static func day(_ date: Date, _ settings: ReligiousSettings, now: Date = .now) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone(settings)
        var style = Date.FormatStyle().month(.abbreviated).day()
        if calendar.component(.year, from: date) != calendar.component(.year, from: now) {
            style = style.year()
        }
        style.timeZone = zone(settings)
        return date.formatted(style)
    }

    /// Calendar days from today to the day of `date` at the chosen place.
    static func daysUntil(_ date: Date, _ settings: ReligiousSettings, now: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone(settings)
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                       to: calendar.startOfDay(for: date)).day ?? 0
    }

    private static func minutes(until date: Date, now: Date) -> Int {
        max(0, Int((date.timeIntervalSince(now) / 60).rounded(.up)))
    }

    /// "4:12"
    static func countdown(to date: Date, now: Date) -> String {
        let total = minutes(until: date, now: now)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func spokenCountdown(to date: Date, now: Date) -> String {
        let total = minutes(until: date, now: now)
        return String(localized: "\(total / 60) hours \(total % 60) minutes")
    }

    /// "9h 00m"
    static func duration(hours: Double) -> String {
        let total = max(0, Int(hours * 60))
        let minutes = String(format: "%02d", total % 60)
        return String(localized: "\(total / 60)h \(minutes)m")
    }
}

/// Traditions without computed times: a short card, then the user's own window.
enum ReligiousTradition: CaseIterable, Hashable {
    case lent, ekadashi, navratri, paryushan, orthodox

    var name: String {
        switch self {
        case .lent: return String(localized: "Lent")
        case .ekadashi: return String(localized: "Ekadashi")
        case .navratri: return String(localized: "Navratri")
        case .paryushan: return String(localized: "Paryushan")
        case .orthodox: return String(localized: "Orthodox fasts")
        }
    }

    var summary: String {
        switch self {
        case .lent: return String(localized: "Often one full meal on fast days")
        case .ekadashi: return String(localized: "Twice a lunar month, often no grains")
        case .navratri: return String(localized: "Nine nights, often simple foods")
        case .paryushan: return String(localized: "Jain fasts, rules vary widely")
        case .orthodox: return String(localized: "Often no meat or dairy")
        }
    }

    var sprite: [[String]] {
        switch self {
        case .lent: return SpriteData.breadLoaf
        case .ekadashi: return SpriteData.soupPot
        case .navratri: return SpriteData.appleAndHoney
        case .paryushan: return SpriteData.sunrise
        case .orthodox: return SpriteData.brothBowl
        }
    }

    var headline: String {
        switch self {
        case .lent: return String(localized: "A SEASON OF LESS")
        case .ekadashi: return String(localized: "THE ELEVENTH DAY")
        case .navratri: return String(localized: "NINE NIGHTS")
        case .paryushan: return String(localized: "A TIME TO REFLECT")
        case .orthodox: return String(localized: "PLANT-BASED DAYS")
        }
    }

    var story: String {
        switch self {
        case .lent:
            return String(localized: "A Christian season before Easter. Some eat one full meal and two small ones on fast days. Many give up one food or habit.")
        case .ekadashi:
            return String(localized: "A Hindu fast on the 11th day of each lunar fortnight. Some take nothing, some only water or fruit. Many avoid grains.")
        case .navratri:
            return String(localized: "A Hindu festival. People fast in many ways: fruit, dairy and simple foods, or one meal a day.")
        case .paryushan:
            return String(localized: "An important Jain time. Fasts vary widely, from one meal a day to boiled water in daylight only.")
        case .orthodox:
            return String(localized: "Orthodox Christian fasts often leave out meat and dairy, and sometimes oil and wine. Some wait until a set time to eat.")
        }
    }

    var cardTitle: String {
        switch self {
        case .lent: return String(localized: "Food or habit?")
        case .ekadashi: return String(localized: "Your way")
        case .navratri, .orthodox: return String(localized: "Some food fasts")
        case .paryushan: return String(localized: "Longer fasts")
        }
    }

    var cardText: String {
        switch self {
        case .lent: return String(localized: "If you are giving something up, no timer is needed.")
        case .ekadashi: return String(localized: "Choose dry or water, and the start and end your family follows.")
        case .navratri: return String(localized: "With fruit or dairy through the day, no timer is needed.")
        case .paryushan: return String(localized: "Talk to a doctor before any fast longer than a day.")
        case .orthodox: return String(localized: "If you eat through the day, no timer is needed.")
        }
    }

    var cardIsWarning: Bool { self == .paryushan }
}
