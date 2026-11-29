import XCTest
@testable import RowCoachKit

/// Phase überspringen, Sprung zum Ausrudern und kleine/grosse Phasenanzeige (Falk 29.11.2026)
final class PlanSkipTests: XCTestCase {
    private let plan = WorkoutPlan(id: "t", name: "2 × 1000", phases: [
        WorkoutPhase(kind: .warmup, durationS: 600),
        WorkoutPhase(kind: .work, distanceM: 1000),
        WorkoutPhase(kind: .rest, durationS: 120),
        WorkoutPhase(kind: .work, distanceM: 1000),
        WorkoutPhase(kind: .cooldown, durationS: 300),
    ])

    func testSkipPhase() {
        var e = PlanEngine(plan: plan)
        e.update(activeTime: 60, elapsedTime: 60, distance: 250, speed: 4)
        XCTAssertTrue(e.skipPhase())
        XCTAssertEqual(e.index, 1)
        XCTAssertEqual(e.skipped, [0])
        XCTAssertEqual(e.phaseStartDistance, 250)
        // Intervall beginnt beim Sprung: 1000 m ab 250 m
        e.update(activeTime: 200, elapsedTime: 200, distance: 1200, speed: 4)
        XCTAssertEqual(e.index, 1)
        e.update(activeTime: 230, elapsedTime: 230, distance: 1260, speed: 4)
        XCTAssertEqual(e.index, 2)
    }

    func testNoSkipInLastPhaseOrTest() {
        var e = PlanEngine(plan: plan)
        XCTAssertTrue(e.skipToCooldown())
        XCTAssertEqual(e.index, 4)
        XCTAssertEqual(e.skipped, [0, 1, 2, 3])
        XCTAssertFalse(e.canSkipPhase)
        XCTAssertFalse(e.skipPhase())
        XCTAssertFalse(e.finished)

        let test = WorkoutPlan(id: "rampe", name: "Rampe", phases: [
            WorkoutPhase(kind: .warmup, durationS: 600),
            WorkoutPhase(kind: .work, durationS: 60, endOnFailure: true),
            WorkoutPhase(kind: .cooldown, durationS: 300),
        ])
        var t = PlanEngine(plan: test)
        XCTAssertFalse(t.canSkipPhase)
        XCTAssertFalse(t.skipPhase())
        XCTAssertFalse(t.skipToCooldown())
    }

    func testCooldownOnlyWhenMoreThanCurrentPhase() {
        var e = PlanEngine(plan: plan)
        XCTAssertTrue(e.canSkipToCooldown)
        e.skipPhase(); e.skipPhase(); e.skipPhase()
        XCTAssertEqual(e.index, 3)
        XCTAssertFalse(e.canSkipToCooldown, "nur noch die laufende Phase davor: überspringen reicht")
        let noCool = WorkoutPlan(id: "n", name: "n", phases: [WorkoutPhase(kind: .work, durationS: 60),
                                                             WorkoutPhase(kind: .rest, durationS: 60)])
        XCTAssertFalse(PlanEngine(plan: noCool).canSkipToCooldown)
    }

    func testResultsMarkSkipped() {
        let marks = [PlanPhaseMark(index: 0, startTime: 0, startDistance: 0),
                     PlanPhaseMark(index: 1, startTime: 60, startDistance: 250),
                     PlanPhaseMark(index: 2, startTime: 300, startDistance: 1250)]
        let r = PlanPhaseResult.compute(plan: plan, marks: marks, samples: [], endTime: 400, endDistance: 1300,
                                        planFinished: false, skipped: [0])
        XCTAssertEqual(r.map(\.completed), [false, true, false])
        XCTAssertEqual(r.map(\.skipped), [true, nil, nil])
    }

    func testPhaseDetailsVisibility() {
        var e = PlanEngine(plan: plan)
        var s = e.update(activeTime: 30, elapsedTime: 30, distance: 120, speed: 4)
        XCTAssertTrue(s.showsPhaseDetails, "Anfang der Phase")
        s = e.update(activeTime: 200, elapsedTime: 200, distance: 800, speed: 4)
        XCTAssertFalse(s.showsPhaseDetails, "Mitte der Phase: klein")
        s = e.update(activeTime: 575, elapsedTime: 575, distance: 2300, speed: 4)
        XCTAssertTrue(s.showsPhaseDetails, "25 s vor dem Wechsel")
        s = e.update(activeTime: 610, elapsedTime: 610, distance: 2440, speed: 4)
        XCTAssertEqual(s.phaseIndex, 1)
        XCTAssertTrue(s.showsPhaseDetails, "neue Phase beginnt")
        s = e.update(activeTime: 700, elapsedTime: 700, distance: 2800, speed: 4)
        XCTAssertFalse(s.showsPhaseDetails)
        s = e.update(activeTime: 780, elapsedTime: 780, distance: 3320, speed: 4)
        XCTAssertTrue(s.showsPhaseDetails, "Distanzphase: 120 m vor Schluss bei 4 m/s = 30 s")
    }

    func testHRLeadDecodes() throws {
        let json = #"[{"id":"puls-x","name":"P","phases":[{"kind":"work","durationS":1800,"hrZone":2,"hrLead":true,"spmMin":18,"spmMax":22}]}]"#
        let p = try XCTUnwrap(WorkoutPlanCatalog.decode(Data(json.utf8)).first)
        XCTAssertEqual(p.phases[0].hrLead, true)
        XCTAssertNil(p.phases[0].paceRange(best2k: 450))
        let back = try JSONDecoder().decode(WorkoutPhase.self, from: JSONEncoder().encode(p.phases[0]))
        XCTAssertEqual(back.hrLead, true)
    }

    func testHRLeadFallbackPace() {
        let p = WorkoutPhase(kind: .work, durationS: 1800, hrZone: 2, hrLead: true)
        let r = p.heartRateFallbackPaceRange(best2k: 480)
        XCTAssertNotNil(r)
        XCTAssertNil(WorkoutPhase(kind: .work, durationS: 60, hrZone: 2).heartRateFallbackPaceRange(best2k: 480))
        XCTAssertLessThan(WorkoutPhase(kind: .work, durationS: 60, hrZone: 4, hrLead: true)
            .heartRateFallbackPaceRange(best2k: 480)!.upperBound, r!.lowerBound)
    }
}
