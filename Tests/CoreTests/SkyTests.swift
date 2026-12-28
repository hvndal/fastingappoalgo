import XCTest
@testable import EmberCore

final class MorphTests: XCTestCase {
    func testThresholdsStayInsideZeroToOne() {
        for y in 0..<24 { for x in 0..<24 {
            let t = Morph.threshold(x: x, y: y)
            XCTAssertTrue(t > 0 && t < 1, "\(x),\(y): \(t)")
        } }
    }

    func testBlendEndpoints() {
        let a = Array(repeating: String(repeating: "A", count: 24), count: 24)
        let b = Array(repeating: String(repeating: "B", count: 24), count: 24)
        XCTAssertEqual(Morph.blend(a, b, progress: 0), a)
        XCTAssertEqual(Morph.blend(a, b, progress: 1), b)
    }

    func testNoBlendFromKetosisOnward() {
        for hours in [18.0, 21, 23.5, 30] {
            XCTAssertEqual(Morph.progress(elapsedHours: hours, heavyCarbs: false), 0, "\(hours)h")
        }
        XCTAssertEqual(Morph.progress(elapsedHours: 15, heavyCarbs: false), 0.5)
        XCTAssertEqual(Morph.progress(elapsedHours: 2.74, heavyCarbs: false), 0.5)
    }
}

final class SolarTests: XCTestCase {
    private var utc: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        utc.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    func testEquinoxAtTheEquator() {
        let place = Coordinate(latitude: 0, longitude: 0)
        let sunset = Solar.time(on: date(2027, 3, 20), at: place, zenith: Solar.horizonZenith,
                                edge: .setting, calendar: utc)!
        let parts = utc.dateComponents([.hour, .minute], from: sunset)
        XCTAssertEqual(parts.hour, 18)
        XCTAssertTrue((8...20).contains(parts.minute!), "\(parts.minute!)")
    }

    func testMidnightSunHasNoSunset() {
        let place = Coordinate(latitude: 78, longitude: 15)
        XCTAssertNil(Solar.time(on: date(2027, 6, 21), at: place, zenith: Solar.horizonZenith,
                                edge: .setting, calendar: utc))
    }

    /// Samoa and the Line Islands keep clocks a day ahead of where the sun puts them.
    func testSunTimesFallOnTheAskedDayPastTheDateLine() {
        let places = [("Pacific/Apia", -13.83, -171.76), ("Pacific/Tongatapu", -21.14, -175.20),
                      ("Pacific/Kiritimati", 1.87, -157.43), ("Pacific/Auckland", -36.85, 174.76),
                      ("Pacific/Honolulu", 21.31, -157.86), ("America/Adak", 51.88, -176.66)]
        for (zone, latitude, longitude) in places {
            var local = Calendar(identifier: .gregorian)
            local.timeZone = TimeZone(identifier: zone)!
            let day = local.date(from: DateComponents(year: 2027, month: 3, day: 20, hour: 12))!
            for edge in [Solar.Edge.rising, .setting] {
                let time = Solar.time(on: day, at: Coordinate(latitude: latitude, longitude: longitude),
                                      zenith: Solar.horizonZenith, edge: edge, calendar: local)!
                XCTAssertEqual(local.component(.day, from: time), 20, "\(zone) \(edge)")
            }
        }
    }

    func testRamadanRunsDawnToSunset() {
        let window = ReligiousCalendar.ramadanWindow(
            on: date(2027, 2, 15), at: Coordinate(latitude: 21.42, longitude: 39.83),
            method: .ummAlQura, timeZone: TimeZone(identifier: "Asia/Riyadh")!)!
        let hours = window.end.timeIntervalSince(window.start) / 3600
        XCTAssertTrue((12...13.5).contains(hours), "\(hours)")
    }
}

final class JewishFastTests: XCTestCase {
    private let zone = TimeZone(identifier: "Asia/Jerusalem")!

    private func day(_ fast: JewishFast, from: String) -> String {
        let format = DateFormatter()
        format.calendar = Calendar(identifier: .gregorian)
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = zone
        format.dateFormat = "yyyy-MM-dd"
        return format.string(from: ReligiousCalendar.nextDay(of: fast, onOrAfter: format.date(from: from)!,
                                                             timeZone: zone)!)
    }

    /// Dates from hebcal.com for 2027.
    func testDates2027() {
        XCTAssertEqual(day(.seventeenthOfTammuz, from: "2027-01-01"), "2027-07-22")
        XCTAssertEqual(day(.tishaBeAv, from: "2027-01-01"), "2027-08-12")
        XCTAssertEqual(day(.gedaliah, from: "2027-01-01"), "2027-10-04")
        XCTAssertEqual(day(.yomKippur, from: "2027-01-01"), "2027-10-11")
    }

    func testMajorFastStartsTheEveningBefore() {
        let day = ReligiousCalendar.nextDay(of: .yomKippur, onOrAfter: Date(timeIntervalSince1970: 1_800_000_000),
                                            timeZone: zone)!
        let window = ReligiousCalendar.window(of: .yomKippur, day: day,
                                              at: Coordinate(latitude: 31.78, longitude: 35.22), timeZone: zone)!
        let hours = window.end.timeIntervalSince(window.start) / 3600
        XCTAssertTrue((24.5...26).contains(hours), "\(hours)")
    }
}
