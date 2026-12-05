import XCTest
@testable import RowCoachKit

// Tests für die wieder zugeordnete Puls-Übergnahme aus Apple Health (WP-H1-kit): Matchen + Merge.

private func makeHRRecord(id: UUID = UUID(), start: Double = 1_800_000_000, minutes: Int = 30,
                          hr: Bool = true, splitCount: Int = 1, phaseCount: Int = 0,
                          demo: Bool = false) -> WorkoutRecord {
    let n = minutes * 60
    let samples = (0..<n).map { i in
        WorkoutSample(time: Double(i) + 0.137, distance: Double(i) * 4.12, pace: 121.37 + Double(i % 7) * 0.5,
                      strokeRate: 20 + i % 5, power: 180 + i % 40, heartRate: hr ? 120 + i % 30 : nil)
    }
    let header = WorkoutHeader(startDate: Date(timeIntervalSince1970: start),
                               endDate: Date(timeIntervalSince1970: start + Double(n)),
                               courseId: "rotsee", courseTitle: "Rotsee", courseLength: 2000,
                               device: WorkoutDevice(source: .pm5, pm5Name: "PM5 123"), appVersion: "0.2.0")
    let totalDistance = Double(n) * 4.12
    let summary = WorkoutSummary(distance: totalDistance, activeDuration: Double(n), totalDuration: Double(n),
                                 averagePace: 121.4, averageSpeed: 4.12, averageStrokeRate: 22, strokeCount: n / 3,
                                 averagePower: 200, maxPower: 260, calories: 300,
                                 averageHeartRate: hr ? 140 : nil, maxHeartRate: hr ? 170 : nil,
                                 heartRateZoneSeconds: hr ? [0, 10, 20, 30, 0, 0] : nil,
                                 completedCourse: true, pauseCount: 0)
    let splits = (0..<splitCount).map { i in
        SplitTime(index: i + 1, endDistance: totalDistance * Double(i + 1) / Double(splitCount),
                  length: totalDistance / Double(splitCount), duration: Double(n) / Double(splitCount),
                  averageStrokeRate: 22, averagePower: 200, averageHeartRate: hr ? 140 : nil)
    }
    let planPhases = (0..<phaseCount).map { i in
        let startTime = Double(n) * Double(i) / Double(phaseCount)
        let endTime = Double(n) * Double(i + 1) / Double(phaseCount)
        let startDistance = totalDistance * Double(i) / Double(phaseCount)
        let endDistance = totalDistance * Double(i + 1) / Double(phaseCount)
        return PlanPhaseResult(index: i, kind: "work", label: "Phase \(i + 1)", startTime: startTime,
                               endTime: endTime, startDistance: startDistance, endDistance: endDistance,
                               averageStrokeRate: 22, averageHeartRate: hr ? 140 : nil, completed: true)
    }
    return WorkoutRecord(id: id, header: header, summary: summary, samples: samples, splits: splits,
                         rrIntervals: hr ? (0..<n).map { 0.8 + Double($0 % 10) * 0.0123 } : nil,
                         planPhases: phaseCount > 0 ? planPhases : nil, demo: demo)
}

/// Dünne Zeitreihe (1 Sample je `spacing` Sekunden), damit Punkte klar voneinander getrennt sind.
private func makeSparseHRRecord(times: [Double], start: Double = 1_800_000_000,
                                 hr: Int = 130) -> WorkoutRecord {
    let startDate = Date(timeIntervalSince1970: start)
    let samples = times.enumerated().map { i, t in
        WorkoutSample(time: t + 0.137, distance: t * 4.12, pace: 121.37, strokeRate: 20,
                      power: 200, heartRate: hr + i % 30)
    }
    let end = (times.last ?? 0) + 30
    let header = WorkoutHeader(startDate: startDate, endDate: startDate.addingTimeInterval(end),
                               courseId: nil, courseTitle: nil, courseLength: nil,
                               device: WorkoutDevice(source: .pm5), appVersion: nil)
    let summary = WorkoutSummary(distance: end * 4.12, activeDuration: end, totalDuration: end,
                                 averagePace: 121.4, averageSpeed: 4.12, averageStrokeRate: 20,
                                 strokeCount: times.count, averagePower: 200, maxPower: 260,
                                 calories: 300, averageHeartRate: nil, maxHeartRate: nil,
                                 heartRateZoneSeconds: nil, completedCourse: false, pauseCount: 0)
    return WorkoutRecord(header: header, summary: summary, samples: samples, splits: [], planPhases: nil)
}

private func points(from record: WorkoutRecord) -> [HeartRatePoint] {
    record.samples.compactMap { s -> HeartRatePoint? in
        guard let hr = s.heartRate else { return nil }
        return HeartRatePoint(date: record.header.startDate.addingTimeInterval(s.time), bpm: hr)
    }
}

final class HealthHeartRateMergeTests: XCTestCase {
    // 1. Matching: externalId == record id gewinnt, auch wenn der Start 10 min daneben liegt.
    func testMatcherPrefersExternalId() {
        let r = makeHRRecord()
        let start = r.header.startDate
        let candidates = [
            HealthWorkoutCandidate(id: "a", start: start.addingTimeInterval(600),
                                  end: start.addingTimeInterval(2400), externalId: r.id.uuidString),
            HealthWorkoutCandidate(id: "b", start: start, end: start.addingTimeInterval(1800))
        ]
        XCTAssertEqual(HealthWorkoutMatcher.bestMatch(for: r, in: candidates)?.id, "a")
    }

    // 2. Matching: recordId == record id gewinnt.
    func testMatcherPrefersRecordId() {
        let r = makeHRRecord()
        let start = r.header.startDate
        let candidates = [
            HealthWorkoutCandidate(id: "a", start: start, end: start.addingTimeInterval(1800)),
            HealthWorkoutCandidate(id: "b", start: start.addingTimeInterval(600),
                                  end: start.addingTimeInterval(2400), recordId: r.id.uuidString)
        ]
        XCTAssertEqual(HealthWorkoutMatcher.bestMatch(for: r, in: candidates)?.id, "b")
    }

    // 3. Matching: +30 s gewinnt gegen −90 s (kleineste Abweichung).
    func testMatcherPicksSmallestOffset() {
        let r = makeHRRecord()
        let start = r.header.startDate
        let candidates = [
            HealthWorkoutCandidate(id: "plus30", start: start.addingTimeInterval(30),
                                  end: start.addingTimeInterval(1830)),
            HealthWorkoutCandidate(id: "minus90", start: start.addingTimeInterval(-90),
                                  end: start.addingTimeInterval(1710))
        ]
        XCTAssertEqual(HealthWorkoutMatcher.bestMatch(for: r, in: candidates)?.id, "plus30")
    }

    // 4. Matching: Start 3 min daneben → nil; Start +60 s mit nur 10 % Überlappung → nil.
    func testMatcherRejectsFarOrMisalignedCandidates() {
        let r = makeHRRecord()
        let start = r.header.startDate

        let far = [HealthWorkoutCandidate(id: "far", start: start.addingTimeInterval(180),
                                          end: start.addingTimeInterval(1980))]
        XCTAssertNil(HealthWorkoutMatcher.bestMatch(for: r, in: far))

        var ride = makeHRRecord(start: r.header.startDate.timeIntervalSince1970, minutes: 1, hr: false)
        ride.header.endDate = start.addingTimeInterval(66)
        ride.summary.totalDuration = 66
        let tinyOverlap = [HealthWorkoutCandidate(id: "tiny", start: start.addingTimeInterval(60),
                                                  end: start.addingTimeInterval(600))]
        XCTAssertNil(HealthWorkoutMatcher.bestMatch(for: ride, in: tinyOverlap))
    }

    // 5. needsHeartRateFromHealth: true nach withoutHealthData(); false bei Fahrt mit Puls; false bei Demo.
    func testNeedsHeartRate() {
        let withHR = makeHRRecord()
        XCTAssertEqual(withHR.needsHeartRateFromHealth, false)
        XCTAssertEqual(withHR.withoutHealthData().needsHeartRateFromHealth, true)

        let demo = makeHRRecord(hr: false, demo: true)
        XCTAssertEqual(demo.needsHeartRateFromHealth, false)
    }

    // 6. Merge-Roundtrip: 1 Hz, 30 min, 2 Splits, 2 Phasen — alles bleibt exakt erhalten.
    func testMergeRoundTrip() throws {
        let original = makeHRRecord(minutes: 30, splitCount: 2, phaseCount: 2)
        let merged = original.withoutHealthData().mergingHeartRates(
            points(from: original).shuffled(), zones: HeartRateZones(maxHR: 190, restHR: 50))
        let m = try XCTUnwrap(merged)
        XCTAssertEqual(m.samples.count, original.samples.count)
        for (a, b) in zip(m.samples, original.samples) {
            XCTAssertEqual(a.heartRate, b.heartRate)
        }

        let hrs = original.samples.compactMap(\.heartRate)
        XCTAssertEqual(m.summary.averageHeartRate, Int((Double(hrs.reduce(0, +)) / Double(hrs.count)).rounded()))
        XCTAssertEqual(m.summary.maxHeartRate, hrs.max())

        let zones = HeartRateZones(maxHR: 190, restHR: 50)
        XCTAssertEqual(m.summary.heartRateZoneSeconds, zones.secondsPerZone(original.samples))

        for (i, split) in original.splits.enumerated() {
            let lower = i == 0 ? 0.0 : original.splits[i - 1].endDistance
            let inSplit = original.samples.filter { s in
                i == 0 ? (s.distance >= lower && s.distance <= split.endDistance)
                       : (s.distance > lower && s.distance <= split.endDistance)
            }.compactMap(\.heartRate)
            let expected = Int((Double(inSplit.reduce(0, +)) / Double(inSplit.count)).rounded())
            XCTAssertEqual(m.splits[i].averageHeartRate, expected)
        }
        let phases = original.planPhases!
        for (i, phase) in phases.enumerated() {
            let inPhase = original.samples.filter { s in
                s.time >= phase.startTime && s.time < phase.endTime
            }.compactMap(\.heartRate)
            let expected = Int((Double(inPhase.reduce(0, +)) / Double(inPhase.count)).rounded())
            XCTAssertEqual(m.planPhases![i].averageHeartRate, expected)
        }

        XCTAssertEqual(m.header.device.heartRateSource, "health")
        XCTAssertNil(m.rrIntervals)
        XCTAssertNil(m.heartRateUnreliable)
    }

    // 7. Toleranz: Punkte 7 s daneben → nil; 3 s daneben → gefüllt.
    func testTolerance() throws {
        // Dünn besetzte Zeitreihe: jeder Sample ist vom nächsten mindestens 20 s entfernt,
        // damit benachbarte Punkte nicht näher sind als die eigene.
        let original = makeSparseHRRecord(times: [0, 20, 40, 60, 80, 100])
        let stripped = original.withoutHealthData()
        let start = original.header.startDate

        let far = original.samples.compactMap { s -> HeartRatePoint? in
            guard let hr = s.heartRate else { return nil }
            return HeartRatePoint(date: start.addingTimeInterval(s.time + 7), bpm: hr)
        }
        XCTAssertNil(stripped.mergingHeartRates(far, zones: nil))

        let close = original.samples.compactMap { s -> HeartRatePoint? in
            guard let hr = s.heartRate else { return nil }
            return HeartRatePoint(date: start.addingTimeInterval(s.time + 3), bpm: hr)
        }
        let merged = try XCTUnwrap(stripped.mergingHeartRates(close, zones: nil))
        XCTAssertEqual(merged.samples.filter { $0.heartRate != nil }.count, original.samples.count)
        for (a, b) in zip(merged.samples, original.samples) {
            XCTAssertEqual(a.heartRate, b.heartRate)
        }
    }

    // 8. Partiell: Punkte nur für die erste Hälfte → zweite Hälfte bleibt ohne Puls.
    func testPartialPoints() throws {
        // Dünn besetzte Zeitreihe: Punkte der ersten Hälfte, Abstand zur zweiten 20 s.
        let original = makeSparseHRRecord(times: [0, 20, 40, 60, 80, 100])
        let stripped = original.withoutHealthData()
        let start = original.header.startDate
        let half = original.samples.count / 2
        let points = original.samples.prefix(half).compactMap { s -> HeartRatePoint? in
            guard let hr = s.heartRate else { return nil }
            return HeartRatePoint(date: start.addingTimeInterval(s.time), bpm: hr)
        }
        let merged = try XCTUnwrap(stripped.mergingHeartRates(points, zones: nil))
        for (i, s) in merged.samples.enumerated() {
            if i < half {
                XCTAssertEqual(s.heartRate, original.samples[i].heartRate)
            } else {
                XCTAssertNil(s.heartRate)
            }
        }
        let firstHalf = original.samples.prefix(half).compactMap(\.heartRate)
        XCTAssertEqual(merged.summary.averageHeartRate,
                       Int((Double(firstHalf.reduce(0, +)) / Double(firstHalf.count)).rounded()))
        XCTAssertEqual(merged.summary.maxHeartRate, firstHalf.max())
    }

    // 9. Keine Punkte / nur bpm 0 → nil; bestehende Pulswerte bleiben erhalten.
    func testNoPointsAndZeroBpmAndExistingKept() throws {
        let original = makeHRRecord(minutes: 1)
        let stripped = original.withoutHealthData()
        XCTAssertNil(stripped.mergingHeartRates([], zones: nil))

        let zeros = original.samples.compactMap { s -> HeartRatePoint? in
            guard s.heartRate != nil else { return nil }
            return HeartRatePoint(date: original.header.startDate.addingTimeInterval(s.time), bpm: 0)
        }
        XCTAssertNil(stripped.mergingHeartRates(zeros, zones: nil))

        var withExisting = original.withoutHealthData()
        withExisting.samples[0].heartRate = 999
        let allSame = original.samples.compactMap { s -> HeartRatePoint? in
            guard s.heartRate != nil else { return nil }
            return HeartRatePoint(date: original.header.startDate.addingTimeInterval(s.time), bpm: 150)
        }
        let merged = try XCTUnwrap(withExisting.mergingHeartRates(allSame, zones: nil))
        XCTAssertEqual(merged.samples[0].heartRate, 999)
        XCTAssertEqual(merged.samples[1].heartRate, 150)
    }

    // 10. Performance: 10 000 Samples + 10 000 Punkte in < 1 s.
    func testPerformanceGuard() {
        let n = 10_000
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let samples = (0..<n).map { i in
            WorkoutSample(time: Double(i) + 0.1, distance: Double(i) * 4.0, pace: 100,
                          strokeRate: 20, power: 200, heartRate: nil)
        }
        let summary = WorkoutSummary(distance: Double(n) * 4.0, activeDuration: Double(n), totalDuration: Double(n),
                                     averagePace: 100, averageSpeed: 4.0, averageStrokeRate: 20,
                                     strokeCount: n / 3, averagePower: 200, maxPower: 260, calories: 300,
                                     averageHeartRate: nil, maxHeartRate: nil, heartRateZoneSeconds: nil,
                                     completedCourse: false, pauseCount: 0)
        let header = WorkoutHeader(startDate: start, endDate: start.addingTimeInterval(Double(n)),
                                   device: WorkoutDevice(source: .pm5))
        let record = WorkoutRecord(header: header, summary: summary, samples: samples, splits: [])
        let points = Array((0..<n).map { i in
            HeartRatePoint(date: start.addingTimeInterval(Double(i) + 0.15), bpm: 140)
        }.reversed())

        let t0 = Date()
        let merged = record.mergingHeartRates(points, zones: nil)
        let elapsed = Date().timeIntervalSince(t0)
        XCTAssertNotNil(merged)
        XCTAssertEqual(merged?.samples.count, n)
        XCTAssertEqual(merged?.samples.filter { $0.heartRate != nil }.count, n)
        XCTAssertLessThan(elapsed, 1.0, "Merge took \(elapsed) s")
    }
}
