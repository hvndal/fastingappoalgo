import XCTest
@testable import EmberCore

final class PhaseEngineTests: XCTestCase {
    func testBoundaries() {
        let cases: [(Double, FastingPhase)] = [
            (0, .fed), (4.99, .fed), (5, .settling), (11.99, .settling), (12, .fatBurn),
            (17.99, .fatBurn), (18, .ketosis), (23.99, .ketosis), (24, .deep), (100, .deep),
        ]
        for (hours, phase) in cases {
            XCTAssertEqual(PhaseEngine.phase(elapsedHours: hours, heavyCarbs: false), phase, "\(hours)h")
        }
    }

    func testHeavyCarbsShiftsLaterPhasesByThreeHours() {
        XCTAssertEqual(PhaseEngine.phase(elapsedHours: 14.9, heavyCarbs: true), .settling)
        XCTAssertEqual(PhaseEngine.phase(elapsedHours: 15, heavyCarbs: true), .fatBurn)
        XCTAssertEqual(PhaseEngine.phase(elapsedHours: 21, heavyCarbs: true), .ketosis)
        XCTAssertEqual(PhaseEngine.phase(elapsedHours: 27, heavyCarbs: true), .deep)
        XCTAssertEqual(PhaseEngine.startHour(of: .settling, heavyCarbs: true), 5)
    }

    func testFutureStartCountsAsZero() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        XCTAssertEqual(PhaseEngine.elapsedHours(start: now.addingTimeInterval(60), now: now), 0)
    }

    func testNextChange() {
        let start = Date(timeIntervalSince1970: 0)
        let next = PhaseEngine.nextChange(start: start, now: start.addingTimeInterval(13 * 3600), heavyCarbs: false)
        XCTAssertEqual(next?.phase, .ketosis)
        XCTAssertEqual(next?.date, start.addingTimeInterval(18 * 3600))
        XCTAssertNil(PhaseEngine.nextChange(start: start, now: start.addingTimeInterval(30 * 3600), heavyCarbs: false))
    }
}

final class PresetTests: XCTestCase {
    func testIDsAreUnique() {
        XCTAssertEqual(Set(Presets.all.map(\.id)).count, Presets.all.count)
    }

    func testNothingExceedsSeventyTwoHours() {
        XCTAssertTrue(Presets.all.compactMap(\.targetHours).allSatisfy { $0 <= 72 })
        XCTAssertEqual(Presets.targetHours(id: "custom", customHours: 500), 72)
        XCTAssertEqual(Presets.targetHours(id: "custom", customHours: 1), 8)
    }

    func testNoMultiDayDryPreset() {
        XCTAssertTrue(Presets.all.filter(\.isDry).allSatisfy { ($0.targetHours ?? 0) <= 25 })
    }

    func testDoctorConfirmationForLongFasts() {
        XCTAssertTrue(Presets.preset(id: "48h").needsDoctorConfirmation)
        XCTAssertFalse(Presets.preset(id: "16-8").needsDoctorConfirmation)
    }

    func testUnknownIDFallsBackToOpen() {
        XCTAssertEqual(Presets.preset(id: "nope").id, "open")
    }
}

final class ReminderPlanTests: XCTestCase {
    func testDefaultPlan() {
        let plan = ReminderPlan.reminders(ReminderOptions())
        XCTAssertEqual(plan.filter { $0.kind == .electrolytes }.map(\.hour), [18, 24, 36, 48])
        XCTAssertEqual(plan.compactMap { r -> Double? in if case .phase = r.kind { return r.hour }; return nil }, [12, 18, 24])
        XCTAssertEqual(plan.map(\.hour), plan.map(\.hour).sorted())
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count)
    }

    func testDryFastNeverPromptsDrinking() {
        let plan = ReminderPlan.reminders(ReminderOptions(isDryFast: true))
        XCTAssertFalse(plan.contains { $0.kind == .electrolytes })
        XCTAssertEqual(plan.first { $0.kind == .stop }?.hour, 30)
    }

    func testRefeedThreshold() {
        XCTAssertFalse(ReminderPlan.needsRefeedNote(elapsedHours: 35.9))
        XCTAssertTrue(ReminderPlan.needsRefeedNote(elapsedHours: 36))
    }
}
