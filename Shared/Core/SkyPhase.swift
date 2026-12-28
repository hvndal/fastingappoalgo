import Foundation

/// Colours behind the home screen for one time of day, as 0xRRGGBB.
public struct SkyPalette: Equatable, Sendable {
    /// Four flat bands, from the top of the screen down to the horizon.
    public let sky: [UInt32]
    public let farHills: UInt32
    public let nearHills: UInt32
    public let grass: UInt32
    public let fog: UInt32
    public let fogShade: UInt32
    /// Colour for text drawn straight onto the top sky band.
    public let text: UInt32

    static let darkText: UInt32 = 0x1F1C1A
    static let lightText: UInt32 = 0xF6F4EA
}

/// The time of day behind the home screen. Worked out on the device: no network or weather.
public enum SkyPhase: String, CaseIterable, Sendable {
    case dawn, day, sunset, night

    /// Zenith of civil dawn and dusk.
    static let civilZenith = 96.0

    /// Local clock times in minutes, used without a stored place or where the sun never
    /// reaches the angles needed.
    private static let clock: [(minute: Int, phase: SkyPhase)] = [
        (5 * 60 + 30, .dawn), (7 * 60 + 30, .day), (17 * 60 + 30, .sunset), (19 * 60 + 30, .night),
    ]

    private struct SunDay {
        let dawn, dayStart, sunsetStart, dusk: Date

        var boundaries: [Date] { [dawn, dayStart, sunsetStart, dusk] }

        func phase(at date: Date) -> SkyPhase? {
            if date >= dawn && date < dayStart { return .dawn }
            if date >= dayStart && date < sunsetStart { return .day }
            if date >= max(sunsetStart, dayStart) && date < dusk { return .sunset }
            return nil
        }
    }

    private static func calendar(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func noon(offset: Int, from date: Date, calendar: Calendar) -> Date {
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        return calendar.date(byAdding: .day, value: offset, to: noon) ?? noon
    }

    private static func sunDay(_ day: Date, place: Coordinate, calendar: Calendar) -> SunDay? {
        func sun(_ zenith: Double, _ edge: Solar.Edge) -> Date? {
            Solar.time(on: day, at: place, zenith: zenith, edge: edge, calendar: calendar)
        }
        guard let dawn = sun(civilZenith, .rising), let sunrise = sun(Solar.horizonZenith, .rising),
              let sunset = sun(Solar.horizonZenith, .setting), let dusk = sun(civilZenith, .setting)
        else { return nil }
        return SunDay(dawn: dawn, dayStart: sunrise.addingTimeInterval(3600),
                      sunsetStart: sunset.addingTimeInterval(-3600), dusk: dusk)
    }

    private static func clockPhase(at date: Date, calendar: Calendar) -> SkyPhase {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return clock.last { minute >= $0.minute }?.phase ?? .night
    }

    /// Dawn runs from civil dawn to an hour after sunrise, sunset from an hour before sunset
    /// to civil dusk, day lies between them and night is everything else.
    public static func phase(at date: Date, place: Coordinate?, timeZone: TimeZone = .current) -> SkyPhase {
        let calendar = calendar(timeZone)
        guard let place,
              let today = sunDay(noon(offset: 0, from: date, calendar: calendar), place: place, calendar: calendar)
        else { return clockPhase(at: date, calendar: calendar) }
        if let phase = today.phase(at: date) { return phase }
        // Far from the equator, or far from the middle of a time zone, a day can spill past midnight.
        for offset in [-1, 1] {
            let day = noon(offset: offset, from: date, calendar: calendar)
            if let phase = sunDay(day, place: place, calendar: calendar)?.phase(at: date) { return phase }
        }
        return .night
    }

    /// The next moment the phase differs from the one at `date`, so views redraw only then.
    public static func nextChange(after date: Date, place: Coordinate?, timeZone: TimeZone = .current) -> Date {
        let calendar = calendar(timeZone)
        let current = phase(at: date, place: place, timeZone: timeZone)
        var candidates: [Date] = []
        for offset in -1...2 {
            let day = noon(offset: offset, from: date, calendar: calendar)
            if let place, let sun = sunDay(day, place: place, calendar: calendar) {
                candidates += sun.boundaries
            } else {
                candidates += clock.compactMap {
                    calendar.date(bySettingHour: $0.minute / 60, minute: $0.minute % 60, second: 0, of: day)
                }
            }
            // Midnight is where a solar day can give way to the clock rule.
            candidates.append(calendar.startOfDay(for: day))
        }
        return candidates.filter { $0 > date }.sorted()
            .first { phase(at: $0, place: place, timeZone: timeZone) != current }
            ?? date.addingTimeInterval(3600)
    }

    /// Sunset and night look the same in light and dark appearance.
    public func palette(dark: Bool) -> SkyPalette {
        switch self {
        case .dawn:
            return dark
                ? SkyPalette(sky: [0x2A2850, 0x453A62, 0x6E4A5A, 0xA8684A], farHills: 0x3A3D62,
                             nearHills: 0x2F4030, grass: 0x2C4A2A, fog: 0x8A82A0, fogShade: 0x6A6488,
                             text: SkyPalette.lightText)
                : SkyPalette(sky: [0xB9B4E0, 0xD9C2D6, 0xF2CDBB, 0xFFD873], farHills: 0x8E92A8,
                             nearHills: 0x6E8B3D, grass: 0x4F7F2A, fog: 0xE9E3EC, fogShade: 0xC9CCD6,
                             text: SkyPalette.darkText)
        case .day:
            return dark
                ? SkyPalette(sky: [0x17314F, 0x1E3D60, 0x2A4E70, 0x3C6484], farHills: 0x2F4A38,
                             nearHills: 0x243E2A, grass: 0x1F3A24, fog: 0x7E94A8, fogShade: 0x5C7288,
                             text: SkyPalette.lightText)
                : SkyPalette(sky: [0x92C4F4, 0xA9D3F7, 0xC7E5F8, 0xE3FCFF], farHills: 0x6E8B3D,
                             nearHills: 0x4F7F2A, grass: 0x306230, fog: 0xE3EAF0, fogShade: 0xC9CCD6,
                             text: SkyPalette.darkText)
        case .sunset:
            return SkyPalette(sky: [0x3A3D72, 0x565A9A, 0xA8462A, 0xE8742F], farHills: 0x5E3A4E,
                              nearHills: 0x3D3632, grass: 0x3F5A2C, fog: 0xB9AFC6, fogShade: 0x8E92A8,
                              text: SkyPalette.lightText)
        case .night:
            return SkyPalette(sky: [0x14132B, 0x1F2048, 0x2E3060, 0x3A3D72], farHills: 0x262850,
                              nearHills: 0x1D2A33, grass: 0x223A30, fog: 0x6E7292, fogShade: 0x52567A,
                              text: SkyPalette.lightText)
        }
    }
}
