import XCTest
@testable import RowCoachKit

/// Ruhige Restzeit „Training noch“ (Falk 05.12.2026): langsamer Tempo-Mittelwert, gleichmässig ablaufende Anzeige,
/// trotzdem genau am Ende einer Distanzphase.
final class PlanRemainingTimeTests: XCTestCase {
    /// 1-s-Schritte; Ruderzeit und Uhrzeit laufen gleich, im Stillstand nur die Uhr
    private struct Feed {
        var active = 0.0, elapsed = 0.0, distance = 0.0
        mutating func row(_ e: inout PlanEngine, speed: Double) -> PlanStatus {
            active += 1; elapsed += 1; distance += speed
            return e.update(activeTime: active, elapsedTime: elapsed, distance: distance, speed: speed)
        }
        mutating func stand(_ e: inout PlanEngine) -> PlanStatus {
            elapsed += 1
            return e.update(activeTime: active, elapsedTime: elapsed, distance: distance, speed: 0)
        }
    }

    private func distancePlan(_ meters: Double...) -> WorkoutPlan {
        WorkoutPlan(id: "d", name: "Distanz", phases: meters.map { WorkoutPhase(kind: .work, distanceM: $0) })
    }

    func testSteadyCountdownWithStrokeWobble() {
        var e = PlanEngine(plan: distancePlan(2000))
        var f = Feed()
        var prev: Double?
        var t = 0
        while true {
            let s = f.row(&e, speed: t % 2 == 0 ? 3.8 : 4.2)
            t += 1
            guard let rd = s.remainingDistance, rd / 4 > 20 else { break }
            if t > 30, let p = prev {
                let step = p - s.estimatedRemaining
                XCTAssertGreaterThanOrEqual(step, 0.6, "t=\(t)")
                XCTAssertLessThanOrEqual(step, 1.4, "t=\(t)")
            }
            prev = s.estimatedRemaining
        }
        XCTAssertGreaterThan(t, 400)
    }

    func testAccurateAtConstantSpeed() {
        var e = PlanEngine(plan: distancePlan(2000))
        var f = Feed()
        for t in 1...480 {
            let s = f.row(&e, speed: 4)
            if t >= 20 { XCTAssertEqual(s.estimatedRemaining, (s.remainingDistance ?? 0) / 4, accuracy: 2, "t=\(t)") }
        }
    }

    func testFollowsSustainedSpeedChange() {
        var e = PlanEngine(plan: distancePlan(3000))
        var f = Feed()
        for _ in 0..<200 { _ = f.row(&e, speed: 4.0) }
        var s = e.status
        for _ in 0..<120 { s = f.row(&e, speed: 4.5) }
        XCTAssertEqual(s.estimatedRemaining, (s.remainingDistance ?? 0) / 4.5, accuracy: 3)
    }

    func testEndSprintIsTracked() {
        var e = PlanEngine(plan: distancePlan(2000))
        var f = Feed()
        var s = e.status
        while (s.remainingDistance ?? 2000) > 120 { s = f.row(&e, speed: 4.0) }
        var checked = 0
        while !s.finished {
            s = f.row(&e, speed: 5.0)
            if let rd = s.remainingDistance, rd >= 10, rd <= 20, !s.finished {
                XCTAssertEqual(s.estimatedRemaining, rd / 5, accuracy: 2, "rd=\(rd)")
                checked += 1
            }
        }
        XCTAssertGreaterThan(checked, 0)
        XCTAssertEqual(s.estimatedRemaining, 0)
    }

    func testSkipSnapsImmediately() {
        var e = PlanEngine(plan: WorkoutPlan(id: "s", name: "Skip", phases: [
            WorkoutPhase(kind: .work, distanceM: 1000), WorkoutPhase(kind: .work, distanceM: 1000),
            WorkoutPhase(kind: .cooldown, durationS: 300),
        ]))
        var f = Feed()
        for _ in 0..<60 { _ = f.row(&e, speed: 4) }
        XCTAssertTrue(e.skipPhase())
        let s = f.row(&e, speed: 4)
        XCTAssertEqual(s.phaseIndex, 1)
        let inPhase = f.distance - e.phaseStartDistance
        XCTAssertEqual(s.estimatedRemaining, (1000 - inPhase) / 4 + 300, accuracy: 3)
    }

    func testRestDoesNotPoisonNextDistancePhase() {
        var e = PlanEngine(plan: WorkoutPlan(id: "r", name: "Pause", phases: [
            WorkoutPhase(kind: .work, distanceM: 500), WorkoutPhase(kind: .rest, durationS: 60, activeRest: false),
            WorkoutPhase(kind: .work, distanceM: 500),
        ]))
        var f = Feed()
        var s = e.status
        while s.phaseIndex == 0 { s = f.row(&e, speed: 4) }
        while s.phaseIndex == 1 { s = f.stand(&e) }
        for _ in 0..<5 { s = f.row(&e, speed: 4) }
        XCTAssertEqual(s.phaseIndex, 2)
        let truth = (s.remainingDistance ?? 0) / 4
        XCTAssertGreaterThanOrEqual(s.estimatedRemaining, 0.8 * truth)
        XCTAssertLessThanOrEqual(s.estimatedRemaining, 1.25 * truth)
    }

    func testTimedPhasesUnchanged() {
        var e = PlanEngine(plan: WorkoutPlan(id: "z", name: "Zeit", phases: [
            WorkoutPhase(kind: .warmup, durationS: 120), WorkoutPhase(kind: .work, durationS: 300),
        ]))
        var f = Feed()
        for t in 1...400 {
            let s = f.row(&e, speed: t % 2 == 0 ? 3.5 : 4.5)
            XCTAssertEqual(s.estimatedRemaining, Double(420 - t), accuracy: 1e-6, "t=\(t)")
        }
    }
}
