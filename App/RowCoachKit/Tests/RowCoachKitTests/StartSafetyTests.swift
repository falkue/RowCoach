import XCTest
@testable import RowCoachKit

/// Sportmedizinische Punkte vom 29.11.2026: Gesundheitsfragen vor harten Programmen, Tagesbefinden vor Tests,
/// Hinweis ohne Pulsgurt, Hitze-Variante, Plausibilität des Pulses, Puls im Coach, Rampen-Hinweis
final class StartSafetyTests: XCTestCase {
    let day: TimeInterval = 86_400
    /// Sonntag, 29.11.2026
    let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func plan(_ id: String, tags: [String] = [], test: PlanTestInfo? = nil, _ phases: [WorkoutPhase]) -> WorkoutPlan {
        WorkoutPlan(id: id, name: id, tags: tags,
                    phases: [WorkoutPhase(kind: .warmup, durationS: 600, hrZone: 2)] + phases
                        + [WorkoutPhase(kind: .cooldown, durationS: 300, hrZone: 1)],
                    test: test)
    }

    private var easy: WorkoutPlan { plan("grundlage-locker-30", tags: ["easy"], [WorkoutPhase(kind: .work, durationS: 1500, hrZone: 2)]) }
    private var threshold: WorkoutPlan {
        plan("schwelle-4x6", tags: ["hard"], [WorkoutPhase(kind: .work, durationS: 360, hrZone: 4),
                                              WorkoutPhase(kind: .rest, durationS: 120, hrZone: 1)])
    }
    private var overThreshold: WorkoutPlan {
        plan("watt-x", tags: ["hard"], [WorkoutPhase(kind: .work, durationS: 180, hrZone: 3, powerPctMin: 100, powerPctMax: 105)])
    }
    private var maxTest: WorkoutPlan {
        plan("test-2000m", tags: ["max"], test: PlanTestInfo(kind: "tt-2000m", allOut: true, evaluator: .timeTrial),
             [WorkoutPhase(kind: .work, distanceM: 2000, hrZone: 5)])
    }
    private var hrLed: WorkoutPlan {
        plan("puls-einstieg-z2-40", tags: ["easy", "hr-led"], [WorkoutPhase(kind: .work, durationS: 2100, hrZone: 2, hrLead: true)])
    }

    private func screen(daysAgo: Double, yes: Bool = false, cleared: Bool = false) -> HealthScreen {
        HealthScreen(answeredAt: now.addingTimeInterval(-daysAgo * day), answers: ["heart": yes],
                     clearanceDate: cleared ? now : nil)
    }

    // MARK: Gesundheitsfragen

    func testHardMeansZoneFourOrOverThreshold() {
        XCTAssertFalse(StartSafety.isHard(easy))
        XCTAssertTrue(StartSafety.isHard(threshold))
        XCTAssertTrue(StartSafety.isHard(overThreshold), "über 100 % der Schwelle zählt auch in Zone 3")
        XCTAssertTrue(StartSafety.isHard(maxTest))
        // genau 100 % ist noch nicht „über der Schwelle“
        XCTAssertFalse(StartSafety.isHard(plan("watt-y", [WorkoutPhase(kind: .work, durationS: 600, hrZone: 3,
                                                                       powerPctMin: 95, powerPctMax: 100)])))
    }

    func testHealthScreenBeforeFirstHardProgramOnlyForBeginnersOrFifty() {
        let rides = (1...20).map { now.addingTimeInterval(-Double($0) * 2 * day) }
        // Einsteiger, ohne Antworten: vor dem harten Programm fragen, vor dem lockeren nicht
        XCTAssertTrue(StartSafety.needsHealthScreen(plan: threshold, screen: nil, isBeginner: true, age: 35,
                                                    rideDates: rides, now: now))
        XCTAssertFalse(StartSafety.needsHealthScreen(plan: easy, screen: nil, isBeginner: true, age: 70,
                                                     rideDates: rides, now: now))
        // erfahren und jünger als 50: nicht vor harten Programmen
        XCTAssertFalse(StartSafety.needsHealthScreen(plan: threshold, screen: nil, isBeginner: false, age: 49,
                                                     rideDates: rides, now: now))
        // ab 50 schon
        XCTAssertTrue(StartSafety.needsHealthScreen(plan: overThreshold, screen: nil, isBeginner: false, age: 50,
                                                    rideDates: rides, now: now))
        // maximale Tests wie bisher für alle
        XCTAssertTrue(StartSafety.needsHealthScreen(plan: maxTest, screen: nil, isBeginner: false, age: nil,
                                                    rideDates: rides, now: now))
        // beantwortet und aktuell: nicht noch einmal
        XCTAssertFalse(StartSafety.needsHealthScreen(plan: threshold, screen: screen(daysAgo: 30), isBeginner: true,
                                                     age: 60, rideDates: rides, now: now))
        XCTAssertTrue(StartSafety.isBeginner(countedRides: 11))
        XCTAssertFalse(StartSafety.isBeginner(countedRides: 12))
    }

    func testScreenExpiresAfterTwelveMonthsOrFourWeekPause() {
        let regular = stride(from: 360.0, through: 1, by: -3).map { now.addingTimeInterval(-$0 * day) }
        XCTAssertFalse(StartSafety.isExpired(screen(daysAgo: 364), rideDates: regular, now: now))
        XCTAssertTrue(StartSafety.isExpired(screen(daysAgo: 365), rideDates: regular, now: now))
        // Pause von 28 Tagen nach den Antworten (dann wieder trainiert)
        let s = screen(daysAgo: 100)
        let withPause = [now.addingTimeInterval(-95 * day), now.addingTimeInterval(-90 * day),
                         now.addingTimeInterval(-62 * day), now.addingTimeInterval(-2 * day)]
        XCTAssertTrue(StartSafety.isExpired(s, rideDates: withPause, now: now))
        // 27 Tage Abstand reichen nicht
        let short = [now.addingTimeInterval(-95 * day), now.addingTimeInterval(-68 * day),
                     now.addingTimeInterval(-41 * day), now.addingTimeInterval(-14 * day)]
        XCTAssertFalse(StartSafety.isExpired(s, rideDates: short, now: now))
        // laufende Pause zählt (letzte Fahrt vor 30 Tagen)
        XCTAssertTrue(StartSafety.isExpired(s, rideDates: [now.addingTimeInterval(-30 * day)], now: now))
        // eine Pause vor den Antworten zählt nicht
        let before = [now.addingTimeInterval(-200 * day), now.addingTimeInterval(-99 * day), now.addingTimeInterval(-80 * day),
                      now.addingTimeInterval(-60 * day), now.addingTimeInterval(-40 * day), now.addingTimeInterval(-20 * day),
                      now.addingTimeInterval(-1 * day)]
        XCTAssertFalse(StartSafety.isExpired(s, rideDates: before, now: now))
        // abgelaufen → vor dem harten Programm erneut fragen
        XCTAssertTrue(StartSafety.needsHealthScreen(plan: threshold, screen: s, isBeginner: true, age: nil,
                                                    rideDates: withPause, now: now))
    }

    func testYesWithoutClearanceRecommendsEasyButDoesNotBlock() {
        XCTAssertTrue(StartSafety.recommendsEasyInstead(plan: threshold, screen: screen(daysAgo: 5, yes: true)))
        XCTAssertFalse(StartSafety.recommendsEasyInstead(plan: threshold, screen: screen(daysAgo: 5, yes: true, cleared: true)))
        XCTAssertFalse(StartSafety.recommendsEasyInstead(plan: easy, screen: screen(daysAgo: 5, yes: true)))
        // maximale Tests bleiben gesperrt (eigene Regel), keine Empfehlung
        XCTAssertFalse(StartSafety.recommendsEasyInstead(plan: maxTest, screen: screen(daysAgo: 5, yes: true)))
        XCTAssertFalse(StartSafety.recommendsEasyInstead(plan: threshold, screen: screen(daysAgo: 5)))
    }

    func testDailyCheckBeforeEveryTestAndStrapHintForHeartRateLed() {
        XCTAssertTrue(StartSafety.needsDailyCheck(maxTest))
        XCTAssertTrue(StartSafety.needsDailyCheck(plan("schwelle-stufentest-puls", [WorkoutPhase(kind: .work, durationS: 240, hrZone: 3)])),
                      "auch submaximale Tests")
        XCTAssertFalse(StartSafety.needsDailyCheck(threshold))
        XCTAssertTrue(StartSafety.needsStrapHint(hrLed, heartRateAvailable: false))
        XCTAssertFalse(StartSafety.needsStrapHint(hrLed, heartRateAvailable: true))
        XCTAssertFalse(StartSafety.needsStrapHint(easy, heartRateAvailable: false))
    }

    func testBundledCatalogEasyAlternativeExists() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("RowCoach/Resources/plans.json")
        guard FileManager.default.fileExists(atPath: url.path) else { throw XCTSkip("plans.json fehlt") }
        let plans = try WorkoutPlanCatalog.load(url: url)
        let easy = try XCTUnwrap(plans.first { $0.id == StartSafety.easyAlternativeId })
        XCTAssertFalse(StartSafety.isHard(easy))
        // Einsteiger-Programme: Zone 4 bzw. über 100 % nur nach mindestens 10 min Einrudern (Prüfung 29.11.2026)
        for p in plans where p.levelID == "Einsteiger" || p.level == "Einsteiger" || p.level == "Beginner" {
            guard let i = p.phases.firstIndex(where: { $0.kind == .work && (($0.hrZone ?? 0) >= 4 || ($0.powerPctMax ?? 0) > 100) })
            else { continue }
            let before = p.phases[..<i].reduce(0.0) { $0 + $1.estimatedSeconds(best2k: 480) }
            XCTAssertGreaterThanOrEqual(before, 600 - 1, "\(p.id): Einrudern vor Zone 4 unter 10 min")
        }
        // Hitze-Varianten passen zu lockeren Programmen ähnlicher Dauer
        let locker50 = try XCTUnwrap(plans.first { $0.id == "puls-einstieg-z2-50" })
        XCTAssertEqual(HeatVariant.variant(for: locker50, in: plans, best2k: 480)?.id, "puls-hitze-z2-50")
        XCTAssertNil(HeatVariant.variant(for: easy, in: plans, best2k: 480), "30 min: keine Hitze-Variante ähnlicher Dauer")
    }

    // MARK: Hitze-Variante

    func testHeatVariantCandidatesAndDuration() {
        let heat50 = plan("puls-hitze-z2-50", tags: ["easy", "hr-led"], [WorkoutPhase(kind: .work, durationS: 2400, hrZone: 2, hrLead: true)])
        let heat80 = plan("puls-hitze-lang-80", tags: ["easy", "hr-led"], [WorkoutPhase(kind: .work, durationS: 4200, hrZone: 2, hrLead: true)])
        let catalog = [heat50, heat80]
        // 55 min locker → 55-min-Hitze-Variante (Dauer inkl. Ein- und Ausrudern)
        let easy55 = plan("grundlage-55", tags: ["easy"], [WorkoutPhase(kind: .work, durationS: 2400, hrZone: 2)])
        XCTAssertEqual(HeatVariant.variant(for: easy55, in: catalog, best2k: 480)?.id, "puls-hitze-z2-50")
        let easy90 = plan("grundlage-90", tags: ["easy"], [WorkoutPhase(kind: .work, durationS: 4500, hrZone: 2)])
        XCTAssertEqual(HeatVariant.variant(for: easy90, in: catalog, best2k: 480)?.id, "puls-hitze-lang-80")
        // hart, Test oder selbst Hitze-Variante: nie
        XCTAssertNil(HeatVariant.variant(for: threshold, in: catalog, best2k: 480))
        XCTAssertNil(HeatVariant.variant(for: heat50, in: catalog, best2k: 480))
        // puls-geführt „moderate“ kommt in Frage, „hard“ nicht
        let ut1 = plan("puls-ut1-2x20", tags: ["moderate", "hr-led"], [WorkoutPhase(kind: .work, durationS: 2400, hrZone: 3, hrLead: true)])
        XCTAssertTrue(HeatVariant.isCandidate(ut1))
        XCTAssertFalse(HeatVariant.isCandidate(plan("puls-schwelle", tags: ["hard", "hr-led"], [])))
    }

    func testHeatVariantOnlyInSummerHalfYear() {
        let cal = TrainingCalendar.swiss()
        func date(_ month: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: month, day: 15))! }
        XCTAssertFalse(HeatVariant.isSummer(date(4), region: "CH"))
        XCTAssertTrue(HeatVariant.isSummer(date(5), region: "CH"))
        XCTAssertTrue(HeatVariant.isSummer(date(9), region: nil))
        XCTAssertFalse(HeatVariant.isSummer(date(10), region: nil))
        XCTAssertFalse(HeatVariant.isSummer(date(7), region: "AU"))
        XCTAssertTrue(HeatVariant.isSummer(date(1), region: "au"))
        XCTAssertTrue(HeatVariant.isSummer(date(11), region: "NZ"))
        XCTAssertFalse(HeatVariant.isSummer(date(4), region: "ZA"))
    }

    // MARK: Plausibilität des Pulses

    func testHeartRateLockedToStrokeRateFlagsOnceAfterSixtySeconds() {
        var m = HeartRateSafetyMonitor()
        // Uhr meldet das Doppelte der Schlagzahl (2 × 24 = 48 ± 3)
        for t in 0..<60 {
            m.update(time: Double(t), heartRate: 47 + t % 3, maxHR: 185, watchMissing: false, strokeRate: 24, power: 150)
        }
        XCTAssertNil(m.implausible)
        m.update(time: 60, heartRate: 48, maxHR: 185, watchMissing: false, strokeRate: 24, power: 150)
        XCTAssertEqual(m.implausible, .strokeRateLock)
        XCTAssertFalse(m.strapCheck, "eigener Befund, nicht „Pulsgurt prüfen“")
        // bleibt für die Fahrt stehen, auch wenn der Puls wieder plausibel ist
        for t in 61..<200 { m.update(time: Double(t), heartRate: 140, maxHR: 185, watchMissing: false, strokeRate: 24, power: 150) }
        XCTAssertEqual(m.implausible, .strokeRateLock)
        m.reset()
        XCTAssertNil(m.implausible)
    }

    func testNoLockFindingForNormalHeartRateOrShortLock() {
        var m = HeartRateSafetyMonitor()
        for t in 0..<600 { m.update(time: Double(t), heartRate: 135, maxHR: 185, watchMissing: false, strokeRate: 22, power: 160) }
        XCTAssertNil(m.implausible)
        // 50 s an der Schlagzahl, dann eine Sekunde daneben: zählt neu
        var n = HeartRateSafetyMonitor()
        for t in 0..<50 { n.update(time: Double(t), heartRate: 26, maxHR: nil, watchMissing: false, strokeRate: 26) }
        n.update(time: 50, heartRate: 120, maxHR: nil, watchMissing: false, strokeRate: 26)
        for t in 51..<100 { n.update(time: Double(t), heartRate: 26, maxHR: nil, watchMissing: false, strokeRate: 26) }
        XCTAssertNil(n.implausible)
        // Pause (Schlagzahl unter 14) wird nicht geprüft
        var o = HeartRateSafetyMonitor()
        for t in 0..<200 { o.update(time: Double(t), heartRate: 20, maxHR: nil, watchMissing: false, strokeRate: 10) }
        XCTAssertNil(o.implausible)
    }

    func testLowHeartRateAtHighPowerAfterSettling() {
        var m = HeartRateSafetyMonitor()
        // Schwelle 200 W, 190 W (95 %), Puls 95 bei Maximalpuls 185 (< 102)
        for t in 0..<179 {
            m.update(time: Double(t), heartRate: 95, maxHR: 185, watchMissing: false, strokeRate: 22, power: 190, thresholdW: 200)
        }
        XCTAssertNil(m.implausible, "erst 2 min hohe Leistung, dann 60 s zu tief")
        m.update(time: 180, heartRate: 95, maxHR: 185, watchMissing: false, strokeRate: 22, power: 190, thresholdW: 200)
        XCTAssertEqual(m.implausible, .lowAtHighPower)
        // ohne Schwelle keine Prüfung; mit geschätztem Maximalpuls bzw. ohne (Grenze 90)
        var n = HeartRateSafetyMonitor()
        for t in 0..<400 { n.update(time: Double(t), heartRate: 95, maxHR: nil, watchMissing: false, strokeRate: 22, power: 190) }
        XCTAssertNil(n.implausible)
        var o = HeartRateSafetyMonitor()
        for t in 0..<400 {
            o.update(time: Double(t), heartRate: 95, maxHR: nil, watchMissing: false, strokeRate: 22, power: 190, thresholdW: 200)
        }
        XCTAssertNil(o.implausible, "ohne Maximalpuls gilt 90 als Grenze")
        // lockere Leistung: tiefer Puls ist normal
        var p = HeartRateSafetyMonitor()
        for t in 0..<400 {
            p.update(time: Double(t), heartRate: 85, maxHR: 185, watchMissing: false, strokeRate: 20, power: 120, thresholdW: 200)
        }
        XCTAssertNil(p.implausible)
    }

    func testRecordFlagIsBackwardCompatibleAndReplaysOldRides() throws {
        let header = WorkoutHeader(startDate: now, endDate: now.addingTimeInterval(120), device: WorkoutDevice(source: .pm5))
        let locked = (0..<120).map { WorkoutSample(time: Double($0), distance: Double($0) * 4, pace: 125, strokeRate: 25,
                                                   power: 180, heartRate: 50) }
        let summary = WorkoutSummary(distance: 480, activeDuration: 120, totalDuration: 120,
                                     averagePace: 125, averageSpeed: 4, averageStrokeRate: 25, strokeCount: 50,
                                     averagePower: 180, maxPower: 200, calories: 10, averageHeartRate: 50,
                                     maxHeartRate: 51, heartRateZoneSeconds: nil, completedCourse: false,
                                     pauseCount: 0)
        var rec = WorkoutRecord(header: header, summary: summary, samples: locked, splits: [])
        // ältere JSONs ohne Feld: dekodieren, Befund aus den Messpunkten
        let json = try rec.jsonData()
        XCTAssertFalse(String(decoding: json, as: UTF8.self).contains("heartRateUnreliable"))
        let old = try WorkoutRecord(jsonData: json)
        XCTAssertNil(old.heartRateUnreliable)
        XCTAssertEqual(old.heartRateImplausibility(), .strokeRateLock)
        XCTAssertTrue(old.heartRateIsUnreliable())
        // markiert: Markierung gilt (false = geprüft, unauffällig)
        rec.heartRateUnreliable = false
        XCTAssertFalse(try WorkoutRecord(jsonData: rec.jsonData()).heartRateIsUnreliable())
        rec.heartRateUnreliable = true
        XCTAssertEqual(try WorkoutRecord(jsonData: rec.jsonData()).heartRateUnreliable, true)
    }

    // MARK: Coach ohne Puls

    func testCoachForgetsHeartRateWhenSignalStops() {
        var s = CoachState(config: CoachConfig())
        s.ingest(CoachInput(time: 0, strokeRate: 22, pace: 130, heartRate: 150))
        XCTAssertNotNil(s.smoothedHeartRate)
        s.ingest(CoachInput(time: 5, strokeRate: 22, pace: 130, heartRate: nil))
        XCTAssertNotNil(s.smoothedHeartRate, "kurze Lücke: Wert bleibt")
        s.ingest(CoachInput(time: 11, strokeRate: 22, pace: 130, heartRate: nil))
        XCTAssertNil(s.smoothedHeartRate, "nach > 10 s ohne Puls keine Puls-Ansagen mehr")
    }

    // MARK: Rampen-Hinweis

    func testRampHintAfterTwoFastWeeks() {
        let cal = TrainingCalendar.swiss()
        let today = cal.startOfDay(for: now)
        func d(_ off: Int) -> Date { cal.date(byAdding: .day, value: off, to: today)! }
        // Trainingsstand 30 → 34 → 38: je +4 bei Stand < 45 (Grenze 3) → Hinweis
        var hint = MetricsTrend.rampHint(fitnessByDay: [d(-14): 30, d(-7): 34, d(0): 38], today: now, calendar: cal)
        XCTAssertEqual(hint?.limit, 3)
        XCTAssertEqual(hint?.lastWeek ?? 0, 4, accuracy: 1e-9)
        // nur eine schnelle Woche: kein Hinweis
        XCTAssertNil(MetricsTrend.rampHint(fitnessByDay: [d(-14): 30, d(-7): 32, d(0): 38], today: now, calendar: cal))
        // Stand ≥ 45: Grenze 5
        XCTAssertNil(MetricsTrend.rampHint(fitnessByDay: [d(-14): 50, d(-7): 54, d(0): 58], today: now, calendar: cal))
        hint = MetricsTrend.rampHint(fitnessByDay: [d(-14): 50, d(-7): 56, d(0): 62], today: now, calendar: cal)
        XCTAssertEqual(hint?.limit, 5)
        // ohne 14 Tage Verlauf: nil
        XCTAssertNil(MetricsTrend.rampHint(fitnessByDay: [d(-7): 10, d(0): 20], today: now, calendar: cal))
    }
}
