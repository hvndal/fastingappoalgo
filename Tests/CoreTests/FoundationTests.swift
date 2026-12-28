import XCTest
@testable import EmberCore

private func calendar(_ zone: String) -> Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: zone)!
    return c
}

private func at(_ zone: String, _ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
    calendar(zone).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

private let london = Cities.all.first { $0.name == "London" }!
private let jerusalem = Cities.all.first { $0.name == "Jerusalem" }!
private let mecca = Cities.all.first { $0.name == "Mecca" }!

final class SkyPhaseTests: XCTestCase {
    private let zone = TimeZone(identifier: "Europe/London")!

    private func phase(_ h: Int, _ min: Int, place: Coordinate?) -> SkyPhase {
        SkyPhase.phase(at: at("Europe/London", 2027, 3, 20, h, min), place: place, timeZone: zone)
    }

    func testClockRuleWithoutAPlace() {
        let cases: [(Int, Int, SkyPhase)] = [
            (0, 0, .night), (5, 29, .night), (5, 30, .dawn), (7, 29, .dawn), (7, 30, .day),
            (17, 29, .day), (17, 30, .sunset), (19, 29, .sunset), (19, 30, .night),
        ]
        for (h, m, expected) in cases {
            XCTAssertEqual(phase(h, m, place: nil), expected, "\(h):\(m)")
        }
    }

    /// London on the March equinox: dawn about 05:30, sunrise 06:03, sunset 18:14, dusk 18:47.
    func testSunRuleInLondon() {
        let place = london.coordinate
        XCTAssertEqual(phase(4, 30, place: place), .night)
        XCTAssertEqual(phase(5, 45, place: place), .dawn)
        XCTAssertEqual(phase(6, 50, place: place), .dawn)
        XCTAssertEqual(phase(7, 20, place: place), .day)
        XCTAssertEqual(phase(17, 0, place: place), .day)
        XCTAssertEqual(phase(17, 30, place: place), .sunset)
        XCTAssertEqual(phase(18, 30, place: place), .sunset)
        XCTAssertEqual(phase(19, 10, place: place), .night)
    }

    func testPolarSummerFallsBackToTheClock() {
        let place = Coordinate(latitude: 78, longitude: 15)
        let oslo = TimeZone(identifier: "Europe/Oslo")!
        XCTAssertEqual(SkyPhase.phase(at: at("Europe/Oslo", 2027, 6, 21, 12), place: place, timeZone: oslo), .day)
        XCTAssertEqual(SkyPhase.phase(at: at("Europe/Oslo", 2027, 6, 21, 1), place: place, timeZone: oslo), .night)
    }

    func testNextChangeIsTheNextBoundary() {
        for place in [Coordinate?.none, london.coordinate] {
            var date = at("Europe/London", 2027, 3, 20, 0, 0)
            var seen: [SkyPhase] = []
            for _ in 0..<4 {
                let next = SkyPhase.nextChange(after: date, place: place, timeZone: zone)
                XCTAssertGreaterThan(next, date)
                let before = SkyPhase.phase(at: next.addingTimeInterval(-60), place: place, timeZone: zone)
                date = next
                let after = SkyPhase.phase(at: next, place: place, timeZone: zone)
                XCTAssertNotEqual(before, after)
                seen.append(after)
            }
            XCTAssertEqual(seen, [.dawn, .day, .sunset, .night])
        }
    }

    func testDarkAppearanceChangesOnlyDawnAndDay() {
        for phase in SkyPhase.allCases {
            XCTAssertEqual(phase.palette(dark: false).sky.count, 4)
            XCTAssertEqual(phase.palette(dark: true).sky.count, 4)
            XCTAssertEqual(phase.palette(dark: true) == phase.palette(dark: false),
                           phase == .sunset || phase == .night)
        }
        XCTAssertEqual(SkyPhase.day.palette(dark: false).text, 0x1F1C1A)
        XCTAssertEqual(SkyPhase.day.palette(dark: true).text, 0xF6F4EA)
    }
}

final class CityTests: XCTestCase {
    func testEveryCityHasARealZoneAndPosition() {
        for city in Cities.all {
            XCTAssertNotNil(TimeZone(identifier: city.timeZoneID ?? ""), city.name)
            XCTAssertTrue(abs(city.coordinate.latitude) < 70 && abs(city.coordinate.longitude) <= 180, city.name)
        }
        XCTAssertEqual(Set(Cities.all.map(\.name)).count, Cities.all.count)
        XCTAssertEqual(Cities.suggested.count, 7)
        XCTAssertEqual(Cities.search("lon").first?.name, "London")
        XCTAssertEqual(Cities.search("sao").first?.name, "São Paulo")
        XCTAssertEqual(Cities.search("  "), Cities.suggested)
    }
}

final class ReligiousScheduleTests: XCTestCase {
    private func status(_ mode: ReligiousMode, _ place: Place?, now: Date, since: Date? = nil,
                        endedAt: Date? = nil, custom: CustomWindow = CustomWindow()) -> ReligiousStatus? {
        ReligiousSchedule.status(mode, settings: ReligiousSettings(place: place, custom: custom),
                                 now: now, since: since, endedAt: endedAt)
    }

    func testModeAndPresetIDsAgree() {
        for mode in [ReligiousMode.ramadan, .jewish(.yomKippur), .jewish(nil), .custom] {
            XCTAssertEqual(ReligiousMode(presetID: mode.presetID), mode)
            XCTAssertEqual(Presets.preset(id: mode.presetID).id, mode.presetID)
            XCTAssertTrue(Presets.preset(id: mode.presetID).isDry)
        }
        XCTAssertNil(ReligiousMode(presetID: "16-8"))
    }

    func testRamadanNeedsAPlace() {
        XCTAssertNil(status(.ramadan, nil, now: at("Asia/Riyadh", 2027, 2, 15)))
    }

    /// Ramadan 1448 begins on 8 February 2027 in the Umm al-Qura calendar.
    func testRamadanIsFoundMonthsAhead() {
        let windows = ReligiousSchedule.windows(.ramadan, settings: ReligiousSettings(place: mecca),
                                                endingAfter: at("Asia/Riyadh", 2026, 10, 1), limit: 3)
        XCTAssertEqual(windows.count, 3)
        let first = calendar("Asia/Riyadh").dateComponents([.month, .day], from: windows[0].start)
        XCTAssertEqual(first.month, 2)
        XCTAssertEqual(first.day, 8)

        let later = ReligiousSchedule.windows(
            .ramadan, settings: ReligiousSettings(place: mecca, ramadanDayOffset: 1),
            endingAfter: at("Asia/Riyadh", 2026, 10, 1), limit: 1)
        XCTAssertEqual(calendar("Asia/Riyadh").component(.day, from: later[0].start), 9)
    }

    func testRamadanDayAndNight() {
        let noon = at("Asia/Riyadh", 2027, 2, 15)
        let day = status(.ramadan, mecca, now: noon)!
        XCTAssertNotNil(day.open)
        XCTAssertEqual(day.open, day.current)
        XCTAssertGreaterThan(day.next!.start, noon)

        // After sunset the fast is still counted until the user says they ate.
        let night = at("Asia/Riyadh", 2027, 2, 15, 21)
        let carried = status(.ramadan, mecca, now: night)!
        XCTAssertEqual(carried.open, day.open)
        XCTAssertNil(carried.current)
        XCTAssertNil(status(.ramadan, mecca, now: night, endedAt: night)!.open)

        // Eating before dawn does not end the next day's fast.
        let morning = at("Asia/Riyadh", 2027, 2, 16, 12)
        XCTAssertNotNil(status(.ramadan, mecca, now: morning, endedAt: night)!.open)
    }

    func testEndingEarlyKeepsTheWindowCurrent() {
        let noon = at("Asia/Riyadh", 2027, 2, 15)
        let result = status(.ramadan, mecca, now: noon.addingTimeInterval(60), endedAt: noon)!
        XCTAssertNil(result.open)
        XCTAssertNotNil(result.current)
    }

    func testAWindowOverBeforeTheModeWasSwitchedOnDoesNotCount() {
        let night = at("Asia/Riyadh", 2027, 2, 15, 22)
        XCTAssertNil(status(.ramadan, mecca, now: night, since: night)!.open)
    }

    func testYomKippurReachesTheDryLimit() {
        let settings = ReligiousSettings(place: jerusalem)
        let window = ReligiousSchedule.windows(.jewish(.yomKippur), settings: settings,
                                               endingAfter: at("Asia/Jerusalem", 2027, 1, 1), limit: 1)[0]
        let at31 = window.start.addingTimeInterval(31 * 3600)
        XCTAssertEqual(status(.jewish(.yomKippur), jerusalem, now: at31)!.open, window)
        let muchLater = window.end.addingTimeInterval(13 * 3600)
        XCTAssertNil(status(.jewish(.yomKippur), jerusalem, now: muchLater)!.open)
    }

    func testAllJewishFastsComeInOrder() {
        let windows = ReligiousSchedule.windows(.jewish(nil), settings: ReligiousSettings(place: jerusalem),
                                                endingAfter: at("Asia/Jerusalem", 2027, 7, 1), limit: 4)
        XCTAssertEqual(windows.map { calendar("Asia/Jerusalem").component(.month, from: $0.end) }, [7, 8, 10, 10])
    }

    func testCustomClockWindowWorksWithoutAPlaceAndCrossesMidnight() {
        let custom = CustomWindow(start: .time(20 * 60), end: .time(4 * 60))
        let now = calendar(TimeZone.current.identifier)
            .date(from: DateComponents(year: 2027, month: 5, day: 10, hour: 23))!
        let result = status(.custom, nil, now: now, custom: custom)!
        XCTAssertEqual(result.current!.end.timeIntervalSince(result.current!.start), 8 * 3600)
        XCTAssertNil(status(.custom, nil, now: now))
    }

    /// Another calculation method moves dawn a little. That is the same fast, so nothing is
    /// stored that would keep counting once the window has gone.
    func testASmallMoveOfTheOpenWindowIsNotCarried() {
        let now = at("Europe/London", 2027, 2, 15)
        func window(_ method: PrayerMethod) -> FastWindow {
            ReligiousSchedule.status(.ramadan, settings: ReligiousSettings(place: london, method: method),
                                     now: now, since: nil, endedAt: nil)!.open!
        }
        let before = window(.muslimWorldLeague), after = window(.isna)
        XCTAssertNotEqual(before.start, after.start)
        XCTAssertFalse(ReligiousSchedule.needsCarry(from: before, to: after, now: now))
    }

    func testARemovedOrReplacedWindowIsCarried() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        func window(_ from: Double) -> FastWindow {
            FastWindow(start: start.addingTimeInterval(from * 3600),
                       end: start.addingTimeInterval((from + 12) * 3600))
        }
        let now = start.addingTimeInterval(9 * 3600)
        XCTAssertTrue(ReligiousSchedule.needsCarry(from: window(0), to: nil, now: now))
        XCTAssertTrue(ReligiousSchedule.needsCarry(from: window(0), to: window(8), now: now))
        XCTAssertFalse(ReligiousSchedule.needsCarry(from: window(0), to: window(1), now: now))
    }

    /// Even a small move may not take a long fast back under 24 hours.
    func testASmallMoveCannotShortenALongFast() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let before = FastWindow(start: start, end: start.addingTimeInterval(25 * 3600))
        let after = FastWindow(start: start.addingTimeInterval(3600), end: before.end)
        XCTAssertTrue(ReligiousSchedule.needsCarry(from: before, to: after,
                                                   now: start.addingTimeInterval(24.5 * 3600)))
    }

    func testNoProgressThroughAWindowOfADayOrMore() {
        let settings = ReligiousSettings(place: jerusalem)
        let after = at("Asia/Jerusalem", 2027, 1, 1)
        let yomKippur = ReligiousSchedule.windows(.jewish(.yomKippur), settings: settings,
                                                  endingAfter: after, limit: 1)[0]
        XCTAssertFalse(yomKippur.allowsProgress)
        let minor = ReligiousSchedule.windows(.jewish(.gedaliah), settings: settings,
                                              endingAfter: after, limit: 1)[0]
        XCTAssertTrue(minor.allowsProgress)
    }

    /// London in June never gets dark enough for the usual dawn angle.
    func testHighLatitudeSummerStillHasADawn() {
        let dawn = ReligiousCalendar.ramadanWindow(on: at("Europe/London", 2027, 6, 21), at: london.coordinate,
                                                   method: .muslimWorldLeague, timeZone: london.timeZone)
        let hour = calendar("Europe/London").component(.hour, from: dawn!.start)
        XCTAssertTrue((2...4).contains(hour), "\(hour)")
    }
}

final class EndGuardTests: XCTestCase {
    func testTwentyFourHoursAndUpNeedsConfirmation() {
        XCTAssertFalse(EndGuard.requiresConfirmation(elapsedHours: 23.999))
        XCTAssertTrue(EndGuard.requiresConfirmation(elapsedHours: 24))
    }

    func testBackdatingCannotQuietlyEndALongFast() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        func ago(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }
        XCTAssertTrue(EndGuard.startChangeRequiresConfirmation(current: ago(30), proposed: ago(1), now: now))
        XCTAssertFalse(EndGuard.startChangeRequiresConfirmation(current: ago(30), proposed: ago(26), now: now))
        XCTAssertFalse(EndGuard.startChangeRequiresConfirmation(current: ago(20), proposed: ago(1), now: now))
    }
}

final class ScheduleTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func window(_ start: Double, _ end: Double) -> FastWindow {
        FastWindow(start: now.addingTimeInterval(start * 3600), end: now.addingTimeInterval(end * 3600))
    }

    private func schedule(fastStart: Date?, open: FastWindow?, windows: [FastWindow],
                          dry: Bool) -> [ScheduledReminder] {
        ReminderPlan.schedule(fastStart: fastStart, openWindow: open, windows: windows,
                              options: ReminderOptions(isDryFast: dry), startLeadMinutes: 45,
                              remindAtEnd: true, now: now)
    }

    private func isPrompt(_ kind: ReminderKind) -> Bool {
        switch kind {
        case .electrolytes, .refeed, .phase: return true
        default: return false
        }
    }

    func testDryWindowsNeverPromptAndDailyWindowsNeverWarnAtThirtyHours() {
        let days = [window(-6, 6), window(18, 30), window(42, 54)]
        let plan = schedule(fastStart: days[0].start, open: days[0], windows: days, dry: true)
        XCTAssertFalse(plan.contains { isPrompt($0.kind) })
        // The next day begins 24 hours later, so only the last window could run to 30 hours,
        // and by then its fast is no longer counted (12 + 12 < 30).
        XCTAssertFalse(plan.contains { $0.kind == .stop })
        XCTAssertEqual(plan.filter { $0.kind == .windowEnding }.count, 3)
        XCTAssertEqual(plan.filter { $0.kind == .windowStarting }.map(\.date),
                       days.dropFirst().map { $0.start.addingTimeInterval(-45 * 60) })
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count)
    }

    func testLongDryWindowWarnsAtThirtyHours() {
        let yomKippur = window(10, 35)
        let ahead = schedule(fastStart: nil, open: nil, windows: [yomKippur], dry: true)
        XCTAssertEqual(ahead.filter { $0.kind == .stop }.map(\.date), [now.addingTimeInterval(40 * 3600)])
        let open = window(-20, 5)
        let running = schedule(fastStart: open.start, open: open, windows: [open], dry: true)
        XCTAssertEqual(running.filter { $0.kind == .stop }.map(\.date), [now.addingTimeInterval(10 * 3600)])
    }

    func testManualDryFastStillWarns() {
        let plan = schedule(fastStart: now, open: nil, windows: [], dry: true)
        XCTAssertEqual(plan.map(\.kind), [.stop])
        // A window beginning first replaces the night-before timer.
        let night = schedule(fastStart: now, open: nil, windows: [window(10, 22)], dry: true)
        XCTAssertFalse(night.contains { $0.kind == .stop })
    }

    func testWaterWindowRemindersStopAtItsEnd() {
        let open = window(0, 20)
        let plan = schedule(fastStart: open.start, open: open, windows: [open], dry: false)
        XCTAssertTrue(plan.contains { $0.kind == .electrolytes })
        XCTAssertTrue(plan.allSatisfy { $0.date <= open.end })
    }
}
