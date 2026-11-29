import XCTest
@testable import RowCoachKit

final class AdvancedMetricsTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let zones = HeartRateZones(maxHR: 185, restHR: 55)

    /// Ein Abschnitt mit konstanten Werten zu 1-Hz-Messpunkten. Leistung 0 = Stopp (Schlagzahl 0, keine Distanz).
    private struct Seg {
        var secs: Int
        var power: Int
        var hr: Int?
        var spm: Int = 20
        /// Tempo s/500 m; nil = aus der Leistung (Concept2-Formel)
        var pace: Double? = nil
    }

    private func samples(_ segs: [Seg]) -> [WorkoutSample] {
        var out: [WorkoutSample] = []
        var t = 0.0, d = 0.0
        for s in segs {
            let moving = s.power > 0
            let pace = moving ? (s.pace ?? ThresholdMath.pace(watts: Double(s.power))) : 0
            for _ in 0..<s.secs {
                out.append(WorkoutSample(time: t, distance: d, pace: pace, strokeRate: moving ? s.spm : 0,
                                         power: s.power, heartRate: s.hr))
                t += 1
                if moving { d += 500 / pace }
            }
        }
        return out
    }

    private func record(_ s: [WorkoutSample], planId: String? = nil, phases: [PlanPhaseResult]? = nil,
                        zoneSeconds: [Double]? = nil, simulator: Bool = false, start: Date? = nil) -> WorkoutRecord {
        let begin = start ?? t0
        var header = WorkoutHeader(startDate: begin, endDate: begin.addingTimeInterval(s.last?.time ?? 0),
                                   device: WorkoutDevice(source: simulator ? .simulator : .pm5))
        header.workoutPlanId = planId
        let summary = WorkoutSummary(distance: s.last?.distance ?? 0, activeDuration: 60, totalDuration: 60,
                                     averagePace: 120, averageSpeed: 4, averageStrokeRate: 20, strokeCount: 20,
                                     averagePower: 150, maxPower: 200, calories: 10, averageHeartRate: nil,
                                     maxHeartRate: nil, heartRateZoneSeconds: zoneSeconds, completedCourse: true,
                                     pauseCount: 0)
        return WorkoutRecord(header: header, summary: summary, samples: s, splits: [], planPhases: phases)
    }

    /// 35 min bei 150 W: 5 min Einrudern (Puls 110), dann 15 min Puls 130 und 15 min Puls 140
    private var steadyDrift: [Seg] {
        [Seg(secs: 300, power: 150, hr: 110), Seg(secs: 900, power: 150, hr: 130), Seg(secs: 900, power: 150, hr: 140)]
    }

    // MARK: Gewichtete Leistung, Intensität, Belastungspunkte

    func testConstantPowerWeightedIntensityAndLoad() {
        let m = AdvancedMetrics.compute(record: record(samples(steadyDrift)), threshold: 200, zones: zones)
        XCTAssertEqual(m.activeSeconds, 2100)
        XCTAssertEqual(m.averagePower, 150, accuracy: 1e-9)
        XCTAssertEqual(m.weightedPower.value ?? 0, 150, accuracy: 1e-6)
        XCTAssertEqual(m.intensity.value ?? 0, 0.75, accuracy: 1e-9)
        // 35/60 h × 0,75² × 100
        XCTAssertEqual(m.loadPoints.value ?? 0, 2100.0 / 3600 * 0.5625 * 100, accuracy: 1e-6)
        XCTAssertEqual(m.variability.value?.coefficientOfVariation ?? -1, 0, accuracy: 1e-9)
        XCTAssertEqual(m.variability.value?.variabilityIndex ?? 0, 1, accuracy: 1e-9)
        XCTAssertEqual(MetricBands.intensity(0.75), .endurance)
        XCTAssertEqual(MetricBands.load(m.loadPoints.value ?? 0), .low)
    }

    func testOneHourAtThresholdIs100Points() {
        let m = AdvancedMetrics.compute(record: record(samples([Seg(secs: 3600, power: 200, hr: 160)])),
                                        threshold: 200, zones: zones)
        XCTAssertEqual(m.loadPoints.value ?? 0, 100, accuracy: 1e-6)
        XCTAssertEqual(MetricBands.intensity(m.intensity.value ?? 0), .threshold)
    }

    func testWeightedPowerExceedsAverageForIntervals() {
        var segs: [Seg] = []
        for _ in 0..<15 { segs += [Seg(secs: 60, power: 250, hr: 160), Seg(secs: 60, power: 100, hr: 140)] }
        let m = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones)
        XCTAssertEqual(m.averagePower, 175, accuracy: 1e-9)
        let w = m.weightedPower.value ?? 0
        XCTAssertGreaterThan(w, 175)
        XCTAssertLessThan(w, 250)
        XCTAssertGreaterThan(m.variability.value?.variabilityIndex ?? 0, 1.05)
        XCTAssertEqual(MetricBands.steadiness(coefficientOfVariation: m.variability.value?.coefficientOfVariation ?? 0),
                       .variable)
        XCTAssertEqual(m.decoupling.reason, .notSteady)
        XCTAssertFalse(m.isAerobicComparable)
    }

    func testWithoutThreshold() {
        let m = AdvancedMetrics.compute(record: record(samples(steadyDrift)), threshold: nil, zones: zones)
        XCTAssertEqual(m.intensity.reason, .noThreshold)
        XCTAssertEqual(m.loadPoints.reason, .noThreshold)
        XCTAssertEqual(m.powerZoneSeconds.reason, .noThreshold)
        XCTAssertNotNil(m.weightedPower.value)
        XCTAssertNotNil(m.decoupling.value, "Entkopplung geht auch ohne Schwelle")
        XCTAssertFalse(m.isAerobicComparable, "ohne Schwelle nicht als aerob einstufbar (je Fahrt)")
    }

    // MARK: Leistung pro Puls und Entkopplung

    func testEfficiencyAndDecoupling() {
        let m = AdvancedMetrics.compute(record: record(samples(steadyDrift)), threshold: 200, zones: zones)
        let meanHR = (300.0 * 110 + 900 * 130 + 900 * 140) / 2100
        XCTAssertEqual(m.efficiency.value ?? 0, 150 / meanHR, accuracy: 1e-9)
        XCTAssertEqual(m.workPerHeartbeat.value ?? 0, 150 * 60 / meanHR, accuracy: 1e-9)
        let d = m.decoupling.value
        XCTAssertNotNil(d)
        // (150/130 − 150/140) / (150/130) = 1 − 130/140 = 7,14 %
        XCTAssertEqual(d?.percent ?? 0, (1 - 130.0 / 140) * 100, accuracy: 1e-9)
        XCTAssertEqual(d?.firstHalfEfficiency ?? 0, 150.0 / 130, accuracy: 1e-9)
        XCTAssertEqual(d?.startTime, 300)
        XCTAssertEqual(d?.midTime, 1200)
        XCTAssertEqual(d?.endTime, 2100)
        XCTAssertEqual(d?.seconds, 1800)
        XCTAssertEqual(d?.firstHalfSpans, [TimeSpan(start: 300, end: 1200)])
        XCTAssertEqual(d?.secondHalfSpans, [TimeSpan(start: 1200, end: 2100)])
        XCTAssertEqual(MetricBands.decoupling(d?.percent ?? 0), .moderate)
        XCTAssertTrue(m.isAerobicComparable)
    }

    func testNoDriftIsGoodAndNegativeDecouplingCountsAsGood() {
        let flat = AdvancedMetrics.compute(record: record(samples([Seg(secs: 2400, power: 140, hr: 130)])),
                                           threshold: 200, zones: zones)
        XCTAssertEqual(flat.decoupling.value?.percent ?? 99, 0, accuracy: 1e-9)
        XCTAssertEqual(MetricBands.decoupling(0), .good)
        let falling = AdvancedMetrics.compute(
            record: record(samples([Seg(secs: 300, power: 140, hr: 120), Seg(secs: 900, power: 140, hr: 135),
                                    Seg(secs: 900, power: 140, hr: 130)])), threshold: 200, zones: zones)
        XCTAssertLessThan(falling.decoupling.value?.percent ?? 99, 0)
        XCTAssertEqual(MetricBands.decoupling(-3), .good)
        XCTAssertEqual(MetricBands.decoupling(12), .notice)
    }

    func testPausesAreExcluded() {
        // dieselbe Fahrt mit einem 5-min-Stopp in der Mitte (Puls fällt): Werte unverändert
        let segs = [Seg(secs: 300, power: 150, hr: 110), Seg(secs: 900, power: 150, hr: 130),
                    Seg(secs: 300, power: 0, hr: 100), Seg(secs: 900, power: 150, hr: 140)]
        let m = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones)
        XCTAssertEqual(m.activeSeconds, 2100)
        XCTAssertEqual(m.averagePower, 150, accuracy: 1e-9)
        XCTAssertEqual(m.weightedPower.value ?? 0, 150, accuracy: 1e-6)
        XCTAssertEqual(m.decoupling.value?.percent ?? 0, (1 - 130.0 / 140) * 100, accuracy: 1e-9)
        // Mitte des Abschnitts nach der Pause (Uhrzeit); die Hälften teilen sich über Rudersekunden
        XCTAssertEqual(m.decoupling.value?.midTime, 1500)
        XCTAssertEqual(m.decoupling.value?.firstHalfSpans, [TimeSpan(start: 300, end: 1200)])
        XCTAssertEqual(m.decoupling.value?.secondHalfSpans, [TimeSpan(start: 1500, end: 2400)])

        // Pause mitten in einer Hälfte: Ende der ersten Hälfte nach 900 Rudersekunden ab Minute 5
        let mid = [Seg(secs: 300, power: 150, hr: 110), Seg(secs: 600, power: 150, hr: 130),
                   Seg(secs: 120, power: 0, hr: 100), Seg(secs: 300, power: 150, hr: 130), Seg(secs: 900, power: 150, hr: 140)]
        let m2 = AdvancedMetrics.compute(record: record(samples(mid)), threshold: 200, zones: zones)
        XCTAssertEqual(m2.decoupling.value?.percent ?? 0, (1 - 130.0 / 140) * 100, accuracy: 1e-9)
        XCTAssertEqual(m2.decoupling.value?.firstHalfSpans, [TimeSpan(start: 300, end: 900), TimeSpan(start: 1020, end: 1320)])
        XCTAssertEqual(m.powerZoneSeconds.value?.reduce(0, +) ?? 0, 2100, accuracy: 1e-9)
    }

    func testGapsLongerThanFiveSecondsCountAsPause() {
        var s = samples([Seg(secs: 1200, power: 150, hr: 130)])
        let shifted = samples([Seg(secs: 1200, power: 150, hr: 130)]).map { x -> WorkoutSample in
            var y = x
            y.time += 1200 + 60   // 60 s ohne Messwert
            y.distance += s.last!.distance
            return y
        }
        s += shifted
        let m = AdvancedMetrics.compute(record: record(s), threshold: 200, zones: zones)
        // die letzte Messung vor der Lücke gilt höchstens 5 s
        XCTAssertEqual(m.activeSeconds, 2400 + 4)
    }

    func testMissingHeartRate() {
        let m = AdvancedMetrics.compute(record: record(samples([Seg(secs: 2400, power: 150, hr: nil)])),
                                        threshold: 200, zones: zones)
        XCTAssertEqual(m.efficiency.reason, .noHeartRate)
        XCTAssertEqual(m.decoupling.reason, .noHeartRate)
        XCTAssertEqual(m.recovery.reason, .noHeartRate)
        XCTAssertEqual(m.heartRateZoneSeconds.reason, .noHeartRate)
        XCTAssertNil(m.averageHeartRate)
        XCTAssertNotNil(m.loadPoints.value)
    }

    func testSparseHeartRateBelowCoverage() {
        // Puls nur in 70 % der Zeit
        let segs = [Seg(secs: 1680, power: 150, hr: 130), Seg(secs: 720, power: 150, hr: nil)]
        let m = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones)
        XCTAssertEqual(m.efficiency.reason, .noHeartRate)
        XCTAssertEqual(m.heartRateCoverage, 0.7, accuracy: 1e-9)
    }

    func testShortRide() {
        let m = AdvancedMetrics.compute(record: record(samples([Seg(secs: 480, power: 150, hr: 130)])),
                                        threshold: 200, zones: zones)
        XCTAssertEqual(m.decoupling.reason, .tooShort)
        XCTAssertEqual(m.efficiency.reason, .tooShort)
        XCTAssertEqual(m.variability.reason, .tooShort)
        XCTAssertNotNil(m.weightedPower.value, "ab 5 min")
        let tiny = AdvancedMetrics.compute(record: record(samples([Seg(secs: 200, power: 150, hr: 130)])),
                                           threshold: 200, zones: zones)
        XCTAssertEqual(tiny.weightedPower.reason, .tooShort)
        XCTAssertEqual(tiny.loadPoints.reason, .tooShort)
    }

    func testTooIntenseForDecoupling() {
        let m = AdvancedMetrics.compute(record: record(samples([Seg(secs: 2400, power: 190, hr: 165)])),
                                        threshold: 200, zones: zones)
        XCTAssertEqual(m.decoupling.reason, .tooIntense)
        XCTAssertFalse(m.isAerobicComparable)
    }

    // MARK: Einteilung

    func testNegativeSplit() {
        // 1000 m in 2:05 /500 m (250 s), dann 1000 m in 2:00 /500 m (240 s)
        let segs = [Seg(secs: 250, power: Int(ThresholdMath.watts(pace: 125).rounded()), hr: 150, pace: 125),
                    Seg(secs: 240, power: Int(ThresholdMath.watts(pace: 120).rounded()), hr: 160, pace: 120)]
        let m = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones)
        let p = m.pacing.value
        XCTAssertEqual(p?.firstHalfPace ?? 0, 125, accuracy: 0.05)
        XCTAssertEqual(p?.secondHalfPace ?? 0, 120, accuracy: 0.05)
        XCTAssertEqual(p?.deltaSeconds ?? 0, -5, accuracy: 0.1)
        XCTAssertEqual(MetricBands.pacing(deltaPercent: p?.deltaPercent ?? 0), .negative)
    }

    func testPacingOnlyForFreeRidesFromOneKilometre() {
        let segs = [Seg(secs: 600, power: 150, hr: 130)]
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(segs), planId: "x"), threshold: 200,
                                               zones: zones).pacing.reason, .structuredWorkout)
        let short = [Seg(secs: 150, power: 150, hr: 130)]
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(short)), threshold: 200,
                                               zones: zones).pacing.reason, .tooShortDistance)
        let even = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones)
        XCTAssertEqual(MetricBands.pacing(deltaPercent: even.pacing.value?.deltaPercent ?? 9), .even)
    }

    // MARK: Meter und Arbeit pro Schlag

    func testDistanceAndWorkPerStroke() {
        // 2:05 /500 m = 4 m/s bei 20 /min → 12 m pro Schlag; 150 W × 3 s = 450 J
        let segs = [Seg(secs: 600, power: 150, hr: 130, spm: 20, pace: 125)]
        let s = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones).strokes.value
        XCTAssertEqual(s?.overall.distancePerStroke ?? 0, 12, accuracy: 1e-6)
        XCTAssertEqual(s?.overall.workPerStroke ?? 0, 450, accuracy: 1e-6)
        XCTAssertEqual(s?.byRateClass.map(\.rateClass), [.from20to23])
        XCTAssertEqual(s?.perMinute.count, 10)
        XCTAssertEqual(s?.perMinute.first?.stat.distancePerStroke ?? 0, 12, accuracy: 1e-6)
    }

    func testStrokesByRateClassAndPhase() {
        let segs = [Seg(secs: 300, power: 120, hr: 120, spm: 18, pace: 125),
                    Seg(secs: 300, power: 200, hr: 150, spm: 26, pace: 125)]
        let phases = [PlanPhaseResult(index: 0, kind: "warmup", label: "Einrudern", startTime: 0, endTime: 300,
                                      startDistance: 0, endDistance: 1200, averageStrokeRate: 18, averageHeartRate: 120,
                                      completed: true),
                      PlanPhaseResult(index: 1, kind: "work", label: "Belastung", startTime: 300, endTime: 600,
                                      startDistance: 1200, endDistance: 2400, averageStrokeRate: 26,
                                      averageHeartRate: 150, completed: true)]
        let s = AdvancedMetrics.compute(record: record(samples(segs), planId: "p", phases: phases), threshold: 200,
                                        zones: zones).strokes.value
        XCTAssertEqual(s?.byRateClass.map(\.rateClass), [.below20, .from24to27])
        XCTAssertEqual(s?.byRateClass.first?.stat.distancePerStroke ?? 0, 4 * 60 / 18, accuracy: 1e-6)
        XCTAssertEqual(s?.byPhase.count, 2)
        XCTAssertEqual(s?.byPhase.last?.stat.workPerStroke ?? 0, 200 * 60 / 26, accuracy: 1e-6)
        XCTAssertEqual(StrokeRateClass(strokeRate: 32), .from32)
        XCTAssertEqual(StrokeRateClass(strokeRate: 19.9), .below20)
    }

    // MARK: Zonen

    func testPowerZones() {
        // T 200: 100 W = 50 % (Zone 1), 140 W = 70 % (Zone 2), 210 W = 105 % (Zone 5)
        let segs = [Seg(secs: 120, power: 100, hr: 110), Seg(secs: 300, power: 140, hr: 125),
                    Seg(secs: 60, power: 210, hr: 160)]
        let z = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones).powerZoneSeconds.value
        XCTAssertEqual(z, [120, 300, 0, 0, 60])
    }

    func testHeartRateZonesFromSummaryOrSeries() {
        let segs = [Seg(secs: 600, power: 150, hr: 130)]
        let stored = [0.0, 1, 2, 3, 4, 5]
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(segs), zoneSeconds: stored), threshold: nil,
                                               zones: zones).heartRateZoneSeconds.value, stored)
        let computed = AdvancedMetrics.compute(record: record(samples(segs)), threshold: nil, zones: zones)
        XCTAssertEqual(computed.heartRateZoneSeconds.value?.reduce(0, +) ?? 0, 600, accuracy: 1e-9)
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(segs)), threshold: nil, zones: nil)
            .heartRateZoneSeconds.reason, .noZones)
    }

    // MARK: Erholungspuls

    func testRecoveryAfterStops() {
        // 3 min an der Schwelle (Puls 170), 90 s Stopp: Puls nach 50 s auf 145 → Abfall 25; dann 3 min (Puls 168),
        // Stopp mit Puls 160 → Abfall 8
        let segs = [Seg(secs: 180, power: 200, hr: 170), Seg(secs: 50, power: 0, hr: 158), Seg(secs: 40, power: 0, hr: 145),
                    Seg(secs: 180, power: 200, hr: 168), Seg(secs: 90, power: 0, hr: 160)]
        let r = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones).recovery.value
        XCTAssertEqual(r?.events.count, 2)
        XCTAssertEqual(r?.events.first?.time, 180)
        XCTAssertEqual(r?.events.first?.drop ?? 0, 25, accuracy: 1e-9)
        XCTAssertEqual(r?.events.last?.drop ?? 0, 8, accuracy: 1e-9)
        XCTAssertEqual(r?.events.first?.activeRest, false)
        XCTAssertEqual(r?.meanDrop ?? 0, 16.5, accuracy: 1e-9)
        XCTAssertEqual(r?.meanPassiveDrop ?? 0, 16.5, accuracy: 1e-9)
        XCTAssertEqual(MetricBands.recovery(drop: 25), .good)
        XCTAssertEqual(MetricBands.recovery(drop: 12), .notice)
    }

    func testRecoveryIgnoresEasyWorkAndShortStops() {
        // locker (100 W = 50 % T) und Stopp zu kurz
        let segs = [Seg(secs: 300, power: 100, hr: 120), Seg(secs: 90, power: 0, hr: 100),
                    Seg(secs: 300, power: 200, hr: 170), Seg(secs: 30, power: 0, hr: 150), Seg(secs: 60, power: 150, hr: 150)]
        let m = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones)
        XCTAssertEqual(m.recovery.reason, .noRecoveryPause)
    }

    func testRecoveryWithPlanAndActiveRest() {
        // Programm: 4 min Belastung, 2 min aktive Pause bei 60 W
        let segs = [Seg(secs: 240, power: 220, hr: 172), Seg(secs: 55, power: 60, hr: 160), Seg(secs: 65, power: 60, hr: 150)]
        let phases = [PlanPhaseResult(index: 0, kind: "work", label: "1", startTime: 0, endTime: 240, startDistance: 0,
                                      endDistance: 1000, averageStrokeRate: 26, averageHeartRate: 172, completed: true),
                      PlanPhaseResult(index: 1, kind: "rest", label: "Pause", startTime: 240, endTime: 360,
                                      startDistance: 1000, endDistance: 1300, averageStrokeRate: 18,
                                      averageHeartRate: 155, completed: true)]
        let r = AdvancedMetrics.compute(record: record(samples(segs), planId: "p", phases: phases), threshold: 200,
                                        zones: zones).recovery.value
        XCTAssertEqual(r?.events.count, 1)
        XCTAssertEqual(r?.events.first?.drop ?? 0, 22, accuracy: 1e-9)
        XCTAssertEqual(r?.events.first?.activeRest, true)
        XCTAssertNil(r?.meanPassiveDrop)
    }

    /// Programm: 2 × (90 s Belastung mit Ziel Zone 5, 2 min Pause im Stillstand)
    private var hardPlan: (plan: WorkoutPlan, phases: [PlanPhaseResult], segs: [Seg]) {
        let plan = WorkoutPlan(id: "hart", name: "Hart", phases: [
            WorkoutPhase(kind: .work, durationS: 90, hrZone: 5, label: "1"),
            WorkoutPhase(kind: .rest, durationS: 120, label: "Pause"),
            WorkoutPhase(kind: .work, durationS: 90, hrZone: 5, label: "2"),
            WorkoutPhase(kind: .rest, durationS: 120, label: "Pause")])
        var phases: [PlanPhaseResult] = []
        for i in 0..<4 {
            let start = Double(i / 2) * 210 + (i % 2 == 0 ? 0 : 90)
            let end = start + (i % 2 == 0 ? 90 : 120)
            phases.append(PlanPhaseResult(index: i, kind: i % 2 == 0 ? "work" : "rest", label: "\(i)", startTime: start,
                                          endTime: end, startDistance: 0, endDistance: 0, averageStrokeRate: nil,
                                          averageHeartRate: nil, completed: true))
        }
        let segs = [Seg(secs: 90, power: 160, hr: 168, spm: 30), Seg(secs: 120, power: 0, hr: 140),
                    Seg(secs: 90, power: 160, hr: 170, spm: 30), Seg(secs: 120, power: 0, hr: 150)]
        return (plan, phases, segs)
    }

    func testRecoveryOnlyAfterHardSections() {
        // ohne Schwelle und ohne Phasenziel: kein Erholungspuls
        let segs = [Seg(secs: 180, power: 120, hr: 170), Seg(secs: 90, power: 0, hr: 140)]
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(segs)), threshold: nil, zones: zones).recovery.reason,
                       .noThreshold)
        // 85 % der Schwelle sind nicht hart genug (Grenze 88 %)
        let medium = [Seg(secs: 180, power: 170, hr: 165), Seg(secs: 90, power: 0, hr: 140)]
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(medium)), threshold: 200, zones: zones)
            .recovery.reason, .noRecoveryPause)
        // Phasenziel hart zählt auch ohne Schwelle (und bei 90 s)
        let h = hardPlan
        let r = AdvancedMetrics.compute(record: record(samples(h.segs), planId: "hart", phases: h.phases),
                                        threshold: nil, zones: zones, plan: h.plan).recovery.value
        XCTAssertEqual(r?.events.map(\.drop), [28, 20])
        XCTAssertEqual(r?.events.map(\.time), [90, 300])
    }

    // MARK: Intervalle

    func testIntervalRepsAndFade() {
        let h = hardPlan
        var segs = h.segs
        segs[2].power = 144   // zweite Wiederholung 10 % schwächer
        let iv = AdvancedMetrics.compute(record: record(samples(segs), planId: "hart", phases: h.phases),
                                         threshold: 200, zones: zones, plan: h.plan).intervals.value
        XCTAssertEqual(iv?.reps.count, 2)
        XCTAssertEqual(iv?.reps.first?.power ?? 0, 160, accuracy: 1e-9)
        XCTAssertEqual(iv?.reps.last?.peakHeartRate, 170)
        XCTAssertEqual(iv?.fadePercent ?? 0, 10, accuracy: 1e-9)
        XCTAssertEqual(iv?.meanPower ?? 0, 152, accuracy: 1e-9)
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(steadyDrift)), threshold: 200, zones: zones)
            .intervals.reason, .noIntervals)
    }

    func testIntervalHistorySamePlan() {
        let base = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func d(_ day: Int, plan: String, power: Double) -> RideMetricsDigest {
            RideMetricsDigest(id: UUID(), date: base.addingTimeInterval(Double(day) * 86_400), workoutPlanId: plan,
                              activeSeconds: 600, averagePower: power, weightedPower: power, intervalMeanPower: power,
                              intervalFadePercent: 5)
        }
        let all = (0..<7).map { d($0, plan: "a", power: 150 + Double($0)) } + [d(3, plan: "b", power: 300)]
        let hist = IntervalAnalysis.history(planId: "a", before: base.addingTimeInterval(6.5 * 86_400), digests: all)
        XCTAssertEqual(hist.map(\.meanPower), [156, 155, 154, 153, 152])
        let now = IntervalAnalysis(reps: [], meanPower: 154 * 1.1, fadePercent: nil)
        XCTAssertEqual(now.change(versus: hist) ?? 0, 10, accuracy: 1e-9)
        XCTAssertNil(now.change(versus: []))
    }

    // MARK: Intensitätsbereiche

    func testIntensityAreasByPowerAndPhaseTarget() {
        // frei: 600 s bei 140 W (70 % → locker), 120 s bei 180 W (90 % → mittel), 60 s bei 220 W (110 % → hart)
        let free = [Seg(secs: 600, power: 140, hr: 130), Seg(secs: 120, power: 180, hr: 150), Seg(secs: 60, power: 220, hr: 165)]
        let a = AdvancedMetrics.compute(record: record(samples(free)), threshold: 200, zones: zones).intensityAreas.value
        XCTAssertEqual(a, IntensityAreas(easySeconds: 600, moderateSeconds: 120, hardSeconds: 60))
        XCTAssertEqual(a?.easyShare ?? 0, 600.0 / 780, accuracy: 1e-9)
        XCTAssertEqual(AdvancedMetrics.compute(record: record(samples(free)), threshold: nil, zones: zones)
            .intensityAreas.reason, .noThreshold)
        // Programm: 160 W = 80 % wären „mittel“, das Phasenziel Zone 5 macht sie „hart“; Pausen ohne Rudern zählen nicht
        let h = hardPlan
        let p = AdvancedMetrics.compute(record: record(samples(h.segs), planId: "hart", phases: h.phases),
                                        threshold: 200, zones: zones, plan: h.plan).intensityAreas.value
        XCTAssertEqual(p, IntensityAreas(easySeconds: 0, moderateSeconds: 0, hardSeconds: 180))
        // ohne Schwelle, aber alles über Phasenziele abgedeckt
        XCTAssertNotNil(AdvancedMetrics.compute(record: record(samples(h.segs), planId: "hart", phases: h.phases),
                                                threshold: nil, zones: zones, plan: h.plan).intensityAreas.value)
        // Digest rechnet gleich
        let dg = RideMetricsDigest(record: record(samples(free)), zones: zones)
        XCTAssertEqual(dg.intensityAreas(threshold: 200), a)
    }

    // MARK: Leistungskurve, Critical Power, Prognose

    func testPowerCurveOfRide() {
        let segs = [Seg(secs: 600, power: 150, hr: 130), Seg(secs: 240, power: 300, hr: 175), Seg(secs: 300, power: 150, hr: 150)]
        let c = AdvancedMetrics.compute(record: record(samples(segs)), threshold: 200, zones: zones).powerCurve
        XCTAssertEqual(c.first { $0.duration == 10 }?.power ?? 0, 300, accuracy: 1e-6)
        XCTAssertEqual(c.first { $0.duration == 240 }?.power ?? 0, 300, accuracy: 1e-6)
        XCTAssertEqual(c.first { $0.duration == 600 }?.power ?? 0, (240.0 * 300 + 360 * 150) / 600, accuracy: 1e-6)
        XCTAssertNil(c.first { $0.duration == 1800 }, "Fahrt kürzer als 30 min")
        let best = PowerCurve.best([c, [PowerCurvePoint(duration: 10, power: 500)]])
        XCTAssertEqual(best.first?.power, 500)
    }

    func testCriticalPowerRecoversModel() {
        // P(t) = W'/t + CP mit CP 250 W, W' 15 000 J
        let curve = [180.0, 240, 600, 1200].map { PowerCurvePoint(duration: $0, power: 15_000 / $0 + 250) }
        let cp = CriticalPower.fit(curve).value
        XCTAssertEqual(cp?.criticalPower ?? 0, 250, accuracy: 1e-6)
        XCTAssertEqual(cp?.wPrime ?? 0, 15_000, accuracy: 1e-3)
        XCTAssertEqual(cp?.r2 ?? 0, 1, accuracy: 1e-9)
        XCTAssertEqual(cp?.criticalPowerError ?? 1, 0, accuracy: 1e-6)
        XCTAssertEqual(CriticalPower.fit(Array(curve.prefix(2))).reason, .notEnoughEfforts)
        let narrow = [180.0, 240, 300].map { PowerCurvePoint(duration: $0, power: 300) }
        XCTAssertEqual(CriticalPower.fit(narrow).reason, .notEnoughEfforts, "Spanne unter Faktor 3")
    }

    func testPrognosis2kUsesThresholdModel() {
        // 7:00 über 2000 m entsprechen P = W(105 s/500 m); dieselbe Leistung als 7-min-Bestwert → Prognose 7:00
        let p2k = ThresholdMath.watts(pace: 105)
        let prog = Prognosis2kModel.predict(curve: [PowerCurvePoint(duration: 420, power: p2k)], exponent: 0.15).value
        XCTAssertEqual(prog?.time ?? 0, 420, accuracy: 0.5)
        XCTAssertLessThanOrEqual(prog?.fastest ?? 0, prog?.time ?? 0)
        XCTAssertGreaterThanOrEqual(prog?.slowest ?? 0, prog?.time ?? 0)
        XCTAssertLessThan((prog?.slowest ?? 0) - (prog?.fastest ?? 0), 2, "Bestwert nahe der 2000-m-Dauer: enge Spanne")
        // aus einem 30-min-Bestwert: breitere Spanne
        let t = ThresholdMath.threshold(fromBest2k: 420, b: 0.15)
        let long = Prognosis2kModel.predict(curve: [PowerCurvePoint(duration: 1800, power: t)], exponent: 0.15).value
        XCTAssertEqual(long?.time ?? 0, 420, accuracy: 0.5)
        XCTAssertGreaterThan((long?.slowest ?? 0) - (long?.fastest ?? 0), 5)
        XCTAssertEqual(Prognosis2kModel.predict(curve: [PowerCurvePoint(duration: 60, power: 400)], exponent: 0.15).reason,
                       .notEnoughEfforts)
    }

    // MARK: Belastung aus anderen Quellen

    func testExternalHeartRatePoints() {
        XCTAssertEqual(ExternalLoad.heartRatePoints(durationSeconds: 3600, averageHeartRate: 165, restHR: 55,
                                                    thresholdHR: 165) ?? 0, 100, accuracy: 1e-9)
        XCTAssertEqual(ExternalLoad.heartRatePoints(durationSeconds: 1800, averageHeartRate: 110, restHR: 55,
                                                    thresholdHR: 165) ?? 0, 12.5, accuracy: 1e-9)
        XCTAssertNil(ExternalLoad.heartRatePoints(durationSeconds: 1800, averageHeartRate: 110, restHR: 170,
                                                  thresholdHR: 165))
    }

    func testExternalLoadsFeedFitnessAndWeeks() {
        let ext = [ExternalLoad(date: day(-1), points: 80, source: "health.cycling")]
        let r = MetricsTrend.compute(digests: [digest(-2)], range: .week, now: now, calendar: cal,
                                     externalLoads: ext) { _ in 200 }
        XCTAssertEqual(r.weeks.last?.externalPoints, 80)
        XCTAssertEqual(r.weeks.last?.totalPoints ?? 0, 136.25, accuracy: 1e-9)
        let yesterday = r.fitness[r.fitness.count - 2]
        XCTAssertEqual(yesterday.load, 80)
        let without = MetricsTrend.compute(digests: [digest(-2)], range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertGreaterThan(r.fitness.last!.fitness, without.fitness.last!.fitness)
    }

    func testEmptyRide() {
        let m = AdvancedMetrics.compute(record: record([]), threshold: 200, zones: zones)
        XCTAssertEqual(m.activeSeconds, 0)
        XCTAssertEqual(m.weightedPower.reason, .tooShort)
        XCTAssertEqual(m.strokes.reason, .tooShort)
        XCTAssertEqual(m.recovery.reason, .noHeartRate)
    }

    // MARK: Digest

    func testDigestMatchesPerRideAndRoundTrips() throws {
        let rec = record(samples([Seg(secs: 300, power: 140, hr: 110), Seg(secs: 900, power: 140, hr: 130),
                                  Seg(secs: 900, power: 140, hr: 140)]))
        let d = RideMetricsDigest(record: rec, zones: zones)
        let m = AdvancedMetrics.compute(record: rec, threshold: 200, zones: zones)
        XCTAssertEqual(d.loadPoints(threshold: 200) ?? 0, m.loadPoints.value ?? -1, accuracy: 1e-9)
        XCTAssertEqual(d.powerZoneSeconds(threshold: 200), m.powerZoneSeconds.value)
        XCTAssertEqual(d.decoupling(threshold: 200) ?? 0, m.decoupling.value?.percent ?? -1, accuracy: 1e-9)
        XCTAssertEqual(d.efficiency ?? 0, m.efficiency.value ?? -1, accuracy: 1e-12)
        XCTAssertTrue(d.isAerobicComparable(threshold: 200))
        XCTAssertFalse(d.isAerobicComparable(threshold: 150), "140 W sind 93 % von 150 W")
        XCTAssertNil(d.decoupling(threshold: 150))
        XCTAssertEqual(d.best20MinPower ?? 0, 140, accuracy: 1e-6)
        XCTAssertEqual(d.workPerHeartbeat ?? 0, (m.efficiency.value ?? 0) * 60, accuracy: 1e-9)
        XCTAssertNotNil(d.efforts["d2000"])
        let back = try JSONDecoder().decode(RideMetricsDigest.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back, d)
        XCTAssertEqual(back.formatVersion, RideMetricsDigest.currentFormatVersion)
    }

    func testSimulatorDigestDoesNotCount() {
        let d = RideMetricsDigest(record: record(samples([Seg(secs: 600, power: 150, hr: 130)]), simulator: true),
                                  zones: zones)
        XCTAssertFalse(d.countsInStats)
        XCTAssertTrue(d.efforts.isEmpty)
    }

    // MARK: Verlauf über Zeiträume

    private let cal = TrainingCalendar.swiss(timeZone: TimeZone(identifier: "Europe/Zurich")!)

    /// Mittwoch, 12 Uhr
    private var now: Date {
        cal.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 12))!
    }

    private func day(_ offset: Int, hour: Int = 8) -> Date {
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now))!
        return cal.date(byAdding: .hour, value: hour, to: d)!
    }

    /// Fahrt mit 1 h und `power` W gewichteter Leistung (bei T 200: 150 W = 56,25 Punkte)
    private func digest(_ offset: Int, power: Double = 150, seconds: Double = 3600, efficiency: Double? = nil,
                        vi: Double? = 1.0, decoupling: Double? = nil, counts: Bool = true,
                        efforts: [String: Double] = [:], best20: Double? = nil, plan: String? = nil,
                        strokes: [RateClassStrokeStat] = []) -> RideMetricsDigest {
        var hist = [Double](repeating: 0, count: RideMetricsDigest.powerBinCount)
        hist[Int(power / 10)] = seconds
        return RideMetricsDigest(id: UUID(), date: day(offset), countsInStats: counts, workoutPlanId: plan,
                                 activeSeconds: seconds,
                                 averagePower: power, weightedPower: power, averageHeartRate: 130, heartRateCoverage: 1,
                                 efficiency: efficiency, variabilityIndex: vi, decouplingPercent: decoupling,
                                 decouplingWeightedPower: decoupling == nil ? nil : power, powerHistogram: hist,
                                 heartRateZoneSeconds: [0, 0, seconds, 0, 0, 0], strokesByRateClass: strokes,
                                 efforts: efforts,
                                 powerCurve: best20.map { [PowerCurvePoint(duration: 1200, power: $0)] } ?? [])
    }

    func testFitnessFatigueFormClosedForm() {
        // 100 Tage jeden Tag 56,25 Punkte
        let rides = (0..<100).map { digest(-99 + $0) }
        let r = MetricsTrend.compute(digests: rides, range: .month, now: now, calendar: cal) { _ in 200 }
        let load = 56.25
        let kFit = 1 - exp(-1.0 / 42), kFat = 1 - exp(-1.0 / 7)
        XCTAssertEqual(r.fitness.count, 30)
        let last = r.fitness.last!
        XCTAssertEqual(last.load, load, accuracy: 1e-9)
        XCTAssertEqual(last.fitness, load * (1 - pow(1 - kFit, 100)), accuracy: 1e-6)
        XCTAssertEqual(last.fatigue, load * (1 - pow(1 - kFat, 100)), accuracy: 1e-6)
        // Form = Vortag Fitness − Vortag Ermüdung
        let prev = r.fitness[r.fitness.count - 2]
        XCTAssertEqual(last.form, prev.fitness - prev.fatigue, accuracy: 1e-9)
        XCTAssertTrue(r.fitnessReliable)
        XCTAssertEqual(MetricBands.form(last.form), .neutral)
        // Anstieg je Woche über 4 Wochen
        let then = load * (1 - pow(1 - kFit, 72))
        XCTAssertEqual(r.rampPerWeek ?? 0, (last.fitness - then) / 4, accuracy: 1e-6)
    }

    func testFormAfterHardBlockAndTaper() {
        // 6 Wochen täglich 150 Punkte (T 200, 1 h bei 245 W), dann 10 Tage Pause: erst müde, dann frisch
        let hard = (0..<42).map { digest(-51 + $0, power: 245) }
        let early = MetricsTrend.compute(digests: Array(hard.prefix(10)), range: .week, now: day(-41, hour: 12),
                                         calendar: cal) { _ in 200 }
        XCTAssertFalse(early.fitnessReliable, "erst 10 Tage Verlauf")
        let afterBlock = MetricsTrend.compute(digests: hard, range: .week, now: day(-9, hour: 12), calendar: cal) { _ in 200 }
        XCTAssertEqual(MetricBands.form(afterBlock.fitness.last!.form), .tired)
        XCTAssertTrue(afterBlock.fitnessReliable)
        let taper = MetricsTrend.compute(digests: hard, range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(MetricBands.form(taper.fitness.last!.form), .fresh)
        XCTAssertEqual(taper.fitness.count, 7)
        XCTAssertEqual(taper.rides, 0)
    }

    func testNoRides() {
        let r = MetricsTrend.compute(digests: [], range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.fitness.count, 7)
        XCTAssertTrue(r.fitness.allSatisfy { $0.fitness == 0 && $0.form == 0 })
        XCTAssertFalse(r.fitnessReliable)
        XCTAssertNil(r.rampPerWeek)
        XCTAssertTrue(r.efficiency.isEmpty)
        XCTAssertNil(r.bests.maxWeekLoad)
    }

    func testWeeksLoadAndZones() {
        // Mittwoch = Tag 0. Diese Woche: Mo (−2) und Mi (0); letzte Woche: Di (−8); Simulator zählt nie
        let rides = [digest(-2), digest(0, power: 210, seconds: 1800), digest(-8), digest(-1, counts: false)]
        let r = MetricsTrend.compute(digests: rides, range: .week, now: now, calendar: cal) { _ in 200 }
        // 7 Tage ab Donnerstag letzter Woche: zwei Kalenderwochen
        XCTAssertEqual(r.weeks.count, 2)
        XCTAssertEqual(r.rides, 2)
        XCTAssertEqual(r.weeks[0].rides, 0, "Di −8 liegt vor dem Zeitraum")
        let thisWeek = r.weeks[1]
        XCTAssertEqual(thisWeek.rides, 2)
        // 56,25 + 0,5 h × 1,05² × 100
        XCTAssertEqual(thisWeek.loadPoints, 56.25 + 0.5 * 1.05 * 1.05 * 100, accuracy: 1e-9)
        XCTAssertEqual(thisWeek.activeSeconds, 5400)
        XCTAssertEqual(thisWeek.heartRateZoneSeconds[2], 5400)
        // 150 W (Klasse 150–160, Mitte 155 = 77,5 %) → Zone 3; 210 W (Mitte 215 = 107,5 %) → Zone 5
        XCTAssertEqual(thisWeek.powerZoneSeconds, [0, 0, 3600, 0, 1800])
        XCTAssertEqual(r.bests.maxWeekLoad?.start, thisWeek.start)
        XCTAssertEqual(r.bests.maxRideLoad?.value ?? 0, 56.25, accuracy: 1e-9)
    }

    func testEfficiencyTrendOnlyComparableRides() {
        // wöchentlich 1,0 → 1,1 → 1,2 W/bpm; dazu eine harte (90 % T) und eine wechselhafte Einheit, die nicht zählen
        let rides = [digest(-21, power: 140, efficiency: 1.0), digest(-14, power: 140, efficiency: 1.1),
                     digest(-7, power: 140, efficiency: 1.2), digest(-5, power: 180, efficiency: 1.5),
                     digest(-3, power: 140, efficiency: 0.5, vi: 1.2), digest(-2, power: 140, efficiency: 1.3, counts: false)]
        let r = MetricsTrend.compute(digests: rides, range: .month, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.efficiency.map(\.workPerHeartbeat), [60, 66, 72])
        XCTAssertEqual(r.efficiencySlopePerWeek ?? 0, 6, accuracy: 1e-6)
        XCTAssertEqual(r.bests.bestWorkPerHeartbeat?.value, 72)
        XCTAssertNil(r.efficiency.last?.deviationPercent, "erst 2 vergleichbare Fahrten davor")
        // Woche: nur 7 Tage → zwei Punkte, keine Steigung
        let w = MetricsTrend.compute(digests: rides, range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(w.efficiency.count, 0)
        XCTAssertNil(w.efficiencySlopePerWeek)
    }

    func testEfficiencyDeviationFromOwnAverage() {
        // drei Fahrten mit 60 J im Schnitt, dann eine mit 66 J → +10 %; eine Fahrt vor 100 Tagen zählt nicht mehr
        let rides = [digest(-100, power: 140, efficiency: 2), digest(-20, power: 140, efficiency: 0.9),
                     digest(-15, power: 140, efficiency: 1.0), digest(-10, power: 140, efficiency: 1.1),
                     digest(-1, power: 140, efficiency: 1.1)]
        let r = MetricsTrend.compute(digests: rides, range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.efficiency.count, 1)
        XCTAssertEqual(r.efficiency.first?.deviationPercent ?? 0, 10, accuracy: 1e-9)
    }

    func testWeeklyRampRate() {
        let rides = (0..<60).map { digest(-59 + $0) }
        let r = MetricsTrend.compute(digests: rides, range: .month, now: now, calendar: cal) { _ in 200 }
        let kFit = 1 - exp(-1.0 / 42)
        func fit(_ n: Int) -> Double { 56.25 * (1 - pow(1 - kFit, Double(n))) }
        // letzte (laufende) Woche: Mo–Mi = Tage 58–60 der Folge; Vorwoche endet nach 57 Tagen
        XCTAssertEqual(r.weeks.last?.fitnessChange ?? 0, fit(60) - fit(57), accuracy: 1e-6)
        XCTAssertGreaterThan(r.weeks.first?.fitnessChange ?? 0, r.weeks.last?.fitnessChange ?? 0)
    }

    func testPeriodPowerCurveCriticalPowerAndPrognosis() {
        func curveDigest(_ offset: Int, _ pts: [(Double, Double)]) -> RideMetricsDigest {
            var d = digest(offset)
            d.powerCurve = pts.map { PowerCurvePoint(duration: $0.0, power: $0.1) }
            return d
        }
        let model: (Double) -> Double = { 15_000 / $0 + 250 }
        let rides = [curveDigest(-5, [(180, model(180)), (240, model(240) - 20)]),
                     curveDigest(-3, [(240, model(240)), (600, model(600))]),
                     curveDigest(-1, [(1200, model(1200))])]
        let r = MetricsTrend.compute(digests: rides, range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.bests.powerCurve.map(\.duration), [180, 240, 600, 1200])
        XCTAssertEqual(r.bests.criticalPower.value?.criticalPower ?? 0, 250, accuracy: 1e-6)
        XCTAssertNotNil(r.bests.prognosis2k.value)
        XCTAssertEqual(r.bests.best20MinPower?.value ?? 0, model(1200), accuracy: 1e-9)
    }

    func testEfficiencyWithoutThresholdUsesHeartRateZones() {
        let rides = [digest(-3, efficiency: 1.1)]
        let r = MetricsTrend.compute(digests: rides, range: .week, now: now, calendar: cal) { _ in nil }
        XCTAssertEqual(r.efficiency.count, 1, "Pulszeit nur in Zone 2")
        XCTAssertTrue(r.missingThreshold)
        XCTAssertEqual(r.weeks.last?.loadPoints, 0)
    }

    func testDecouplingTrendRespectsThresholdAtDate() {
        let rides = [digest(-10, power: 140, decoupling: 3), digest(-4, power: 190, decoupling: 12)]
        let r = MetricsTrend.compute(digests: rides, range: .month, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.decoupling.map(\.value), [3], "190 W sind 95 % der Schwelle")
        XCTAssertEqual(r.bests.lowestDecoupling?.value, 3)
        // Schwelle je Datum: früher höher
        let byDate = MetricsTrend.compute(digests: rides, range: .month, now: now, calendar: cal) { d in
            d < self.day(-5) ? 200 : 250
        }
        XCTAssertEqual(byDate.decoupling.map(\.value), [3, 12])
    }

    func testDistancePerStrokeByRateClass() {
        func stat(_ dps: Double) -> StrokeStat {
            StrokeStat(distancePerStroke: dps, workPerStroke: 400, strokeRate: 20, seconds: 600, strokes: 200)
        }
        let rides = [digest(-6, strokes: [RateClassStrokeStat(rateClass: .from20to23, stat: stat(11.5))]),
                     digest(-2, strokes: [RateClassStrokeStat(rateClass: .from20to23, stat: stat(11.9)),
                                          RateClassStrokeStat(rateClass: .from24to27, stat: stat(10.2))])]
        let r = MetricsTrend.compute(digests: rides, range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.distancePerStroke[.from20to23]?.map(\.value), [11.5, 11.9])
        XCTAssertEqual(r.distancePerStroke[.from24to27]?.map(\.value), [10.2])
        XCTAssertEqual(r.workPerStroke[.from20to23]?.count, 2)
        XCTAssertNil(r.distancePerStroke[.from32])
    }

    func testBestsInRange() {
        let rides = [digest(-40, efforts: ["d2000": 450], best20: 260),
                     digest(-10, efforts: ["d2000": 470, "t1800": 7000], best20: 230),
                     digest(-3, efforts: ["d2000": 465, "t1800": 6900], best20: 240)]
        let r = MetricsTrend.compute(digests: rides, range: .month, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.bests.efforts["d2000"]?.value, 465, "kürzere Zeit ist besser; −40 liegt vor dem Zeitraum")
        XCTAssertEqual(r.bests.efforts["t1800"]?.value, 7000, "weitere Distanz ist besser")
        XCTAssertEqual(r.bests.best20MinPower?.value, 240)
        let year = MetricsTrend.compute(digests: rides, range: .year, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(year.bests.efforts["d2000"]?.value, 450)
        XCTAssertEqual(year.weeks.count, 53)
    }

    func testRangesAndRampBands() {
        XCTAssertEqual(MetricsRange.allCases.map(\.days), [7, 30, 91, 365])
        XCTAssertEqual(MetricBands.ramp(perWeek: 4), .good)
        XCTAssertEqual(MetricBands.ramp(perWeek: 6), .moderate)
        XCTAssertEqual(MetricBands.ramp(perWeek: 8), .notice)
    }

    func testTrendFromRealRecords() {
        // Ende zu Ende: Digests aus Fahrten, Woche mit zwei gleichmässigen Einheiten
        let rec1 = record(samples([Seg(secs: 2400, power: 140, hr: 130)]), start: day(-3))
        let rec2 = record(samples([Seg(secs: 2400, power: 145, hr: 128)]), start: day(-1))
        let digests = [rec1, rec2].map { RideMetricsDigest(record: $0, zones: zones) }
        let r = MetricsTrend.compute(digests: digests, range: .week, now: now, calendar: cal) { _ in 200 }
        XCTAssertEqual(r.rides, 2)
        XCTAssertEqual(r.efficiency.count, 2)
        XCTAssertEqual(r.efficiency.last?.workPerHeartbeat ?? 0, 145.0 * 60 / 128, accuracy: 1e-6)
        XCTAssertEqual(r.decoupling.map(\.value), [0, 0])
        XCTAssertEqual(r.distancePerStroke[.from20to23]?.count, 2)
    }
}
