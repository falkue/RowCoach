import XCTest
#if canImport(FoundationXML)
import FoundationXML
#endif
@testable import RowCoachKit

/// Datenexport (docs/EXPORT.md): Transferobjekte, CSV, TCX, ZIP, Schema und der ganze Rundlauf mit Beispielfahrten.
final class ExportTests: XCTestCase {
    static let tz = TimeZone(identifier: "Europe/Zurich")!
    /// 28.11.2026, 18:00 Ortszeit
    static let now = Date(timeIntervalSince1970: 1_795_885_200)

    // MARK: Beispieldaten (synthetisch)

    struct Seg {
        var secs: Int
        var power: Int
        var hr: Int?
        var spm = 22
    }

    static func samples(_ segs: [Seg]) -> [WorkoutSample] {
        var out: [WorkoutSample] = []
        var t = 0.0, d = 0.0
        for s in segs {
            let moving = s.power > 0
            let pace = moving ? ThresholdMath.pace(watts: Double(s.power)) : 0
            for i in 0..<s.secs {
                let hr = s.hr.map { $0 + (i % 7) - 3 }
                out.append(WorkoutSample(time: t, distance: d, pace: pace, strokeRate: moving ? s.spm : 0,
                                         power: s.power, heartRate: hr))
                t += 1
                if moving { d += 500 / pace }
            }
        }
        return out
    }

    static func record(id: UUID = UUID(), daysAgo: Double, segs: [Seg], source: WorkoutDevice.Source = .pm5,
                       planId: String? = nil, phases: [PlanPhaseResult]? = nil, effort: WorkoutEffort? = nil,
                       demo: Bool? = nil, unreliable: Bool? = nil) -> WorkoutRecord {
        let s = samples(segs)
        let start = now.addingTimeInterval(-daysAgo * 86400 - 3600)
        let active = Double(s.filter { $0.strokeRate > 0 }.count)
        let dist = s.last?.distance ?? 0
        var header = WorkoutHeader(startDate: start, endDate: start.addingTimeInterval(s.last?.time ?? 0),
                                   courseId: "rotsee", courseTitle: "Rotsee", courseLength: 2000,
                                   device: WorkoutDevice(source: source, pm5Name: "PM5 430000000",
                                                         heartRateSensorName: "HRM-Pro", heartRateSource: "strap"),
                                   appVersion: "1.0")
        header.workoutPlanId = planId
        header.workoutPlanName = planId.map { _ in "2 × 100 s" }
        let powered = s.filter { $0.power > 0 }
        let avgPower = powered.isEmpty ? 0 : powered.reduce(0) { $0 + $1.power } / powered.count
        let hrs = s.compactMap(\.heartRate)
        var splits: [SplitTime] = []
        var idx = 1
        var lastT = 0.0
        for p in s where p.distance >= Double(idx) * 500 {
            splits.append(SplitTime(index: idx, endDistance: Double(idx) * 500, length: 500, duration: p.time - lastT,
                                    averageStrokeRate: 22, averagePower: avgPower, averageHeartRate: 140))
            lastT = p.time
            idx += 1
        }
        let summary = WorkoutSummary(distance: dist, activeDuration: active, totalDuration: s.last?.time ?? 0,
                                     averagePace: active > 0 ? active / dist * 500 : 0, averageSpeed: dist / max(active, 1),
                                     averageStrokeRate: 22, strokeCount: Int(active / 60 * 22), averagePower: avgPower,
                                     maxPower: s.map(\.power).max() ?? 0, calories: 300,
                                     averageHeartRate: hrs.isEmpty ? nil : hrs.reduce(0, +) / hrs.count,
                                     maxHeartRate: hrs.max(), heartRateZoneSeconds: [60, 300, 600, 400, 100, 0],
                                     completedCourse: true, pauseCount: s.contains { $0.strokeRate == 0 } ? 1 : 0,
                                     activeCalories: 250)
        return WorkoutRecord(id: id, header: header, summary: summary, samples: s, splits: splits,
                             rrIntervals: [0.41, 0.42, 0.405], planPhases: phases, effort: effort, demo: demo,
                             heartRateUnreliable: unreliable)
    }

    static let steadyId = UUID(uuidString: "1A2B3C4D-0000-4000-8000-000000000001")!
    static let intervalId = UUID(uuidString: "5E6F7A8B-0000-4000-8000-000000000002")!
    static let simId = UUID(uuidString: "9C0D1E2F-0000-4000-8000-000000000003")!
    static let oldId = UUID(uuidString: "33333333-0000-4000-8000-000000000004")!

    static var records: [WorkoutRecord] {
        let steady = record(id: steadyId, daysAgo: 2, segs: [Seg(secs: 300, power: 140, hr: 120),
                                                             Seg(secs: 1500, power: 170, hr: 145)],
                            effort: WorkoutEffort(estimate: 5, estimateBasis: "heartRate", userScore: 6,
                                                  ratedAt: now.addingTimeInterval(-2 * 86400)))
        let phases = [
            PlanPhaseResult(index: 0, kind: "warmup", label: "Einrudern", startTime: 0, endTime: 300, startDistance: 0,
                            endDistance: 1100, averageStrokeRate: 20, averageHeartRate: 118, completed: true),
            PlanPhaseResult(index: 1, kind: "work", label: "Intervall 1", startTime: 300, endTime: 400,
                            startDistance: 1100, endDistance: 1500, averageStrokeRate: 30, averageHeartRate: 165,
                            completed: true),
            PlanPhaseResult(index: 2, kind: "rest", label: "Pause", startTime: 400, endTime: 460, startDistance: 1500,
                            endDistance: 1500, averageStrokeRate: nil, averageHeartRate: 140, completed: true),
            PlanPhaseResult(index: 3, kind: "work", label: "Intervall 2", startTime: 460, endTime: 560,
                            startDistance: 1500, endDistance: 1900, averageStrokeRate: 30, averageHeartRate: 168,
                            completed: true),
        ]
        let interval = record(id: intervalId, daysAgo: 1, segs: [Seg(secs: 300, power: 130, hr: 118),
                                                                 Seg(secs: 100, power: 300, hr: 165, spm: 30),
                                                                 Seg(secs: 60, power: 0, hr: 140),
                                                                 Seg(secs: 100, power: 300, hr: 168, spm: 30)],
                              planId: "intervalle-2x100s", phases: phases,
                              effort: WorkoutEffort(estimate: 8, estimateBasis: "heartRate"))
        let sim = record(id: simId, daysAgo: 3, segs: [Seg(secs: 600, power: 150, hr: nil)], source: .simulator)
        let old = record(id: oldId, daysAgo: 400, segs: [Seg(secs: 900, power: 160, hr: 140)])
        return [steady, interval, sim, old]
    }

    static var thresholdProfile: ThresholdProfile {
        var p = ThresholdProfile(heart: HeartProfile(maxHR: 188, maxHRSource: "measured", restHR: 52, lthr: 168,
                                                     lthrSource: "test30", lthrDate: now.addingTimeInterval(-40 * 86400),
                                                     birthYear: 1975))
        var old = ThresholdEstimate(kind: .manual2k, date: now.addingTimeInterval(-90 * 86400), powerW: 190, sigmaPct: 6,
                                    details: ["t2k": 445])
        old.status = ThresholdEstimate.Status.superseded.rawValue
        var test = ThresholdEstimate(kind: .timeTrial, date: now.addingTimeInterval(-40 * 86400), powerW: 205,
                                     sigmaPct: 4, planId: "schwelle-test-20min", workoutId: oldId, details: ["p": 215, "t": 1200])
        test.status = ThresholdEstimate.Status.active.rawValue
        test.notes = ["extrapolated"]
        p.estimates = [test, old]
        p.healthScreen = HealthScreen(answeredAt: now.addingTimeInterval(-41 * 86400),
                                      answers: ["heart": false, "chestPain": false, "medication": true],
                                      clearanceDate: now.addingTimeInterval(-41 * 86400))
        return p
    }

    static var program: ActiveTrainingProgram {
        var a = ActiveTrainingProgram(programId: "plan-2k-8w", startDate: now.addingTimeInterval(-6 * 86400),
                                      weekdays: [.monday, .wednesday, .saturday])
        a.runs = [ProgramWeekRun(run: 1, programId: "plan-2k-8w", week: 1, cycle: 0,
                                 start: now.addingTimeInterval(-6 * 86400), end: now.addingTimeInterval(86400),
                                 extendedDays: 0, repeated: false, deload: false, rescheduledHard: 0, closed: false)]
        a.sessions = [
            ScheduledProgramSession(run: 1, week: 1, programId: "plan-2k-8w", slot: 1, planId: "intervalle-2x100s",
                                    originalPlanId: "intervalle-2x100s", intensity: .hard, originalIntensity: .hard,
                                    optional: false, event: false, note: "", date: now.addingTimeInterval(-86400),
                                    originalDate: now.addingTimeInterval(-86400), status: .done, skipReason: nil,
                                    workoutId: intervalId, completedAt: now.addingTimeInterval(-86400), effort: 8,
                                    workPace: 101.5, testEvaluated: nil),
            ScheduledProgramSession(run: 1, week: 1, programId: "plan-2k-8w", slot: 2, planId: "grundlage-30",
                                    originalPlanId: "grundlage-30", intensity: .easy, originalIntensity: .easy,
                                    optional: false, event: false, note: "locker", date: now.addingTimeInterval(86400),
                                    originalDate: nil, status: .planned, skipReason: nil, workoutId: nil,
                                    completedAt: nil, effort: nil, workPace: nil, testEvaluated: nil),
        ]
        a.notices = [ProgramNotice(kind: .paceLowered, date: now.addingTimeInterval(-86400), value: 2, week: 1)]
        return a
    }

    static var defaults: [String: Any] {
        [
            ExportKeys.maxHR: 188, ExportKeys.restHR: 52, ExportKeys.best2k: 430.0, ExportKeys.weightKg: 78.5,
            ExportKeys.weightAsOf: now.addingTimeInterval(-10 * 86400).timeIntervalSince1970,
            ExportKeys.coachStyle: "cox", ExportKeys.pauseAfter: 8.0, ExportKeys.targetsInWatts: true,
            ExportKeys.weeklyGoal: 4, ExportKeys.heartRateOff: false, ExportKeys.devicePM5: "UUID-PM5",
            ExportKeys.deviceKind: "pm5", ExportKeys.researchConsent: false,
            ExportKeys.retestDismissed: ["reentry": now.addingTimeInterval(-86400).timeIntervalSince1970],
            ExportKeys.pauses: try! JSONEncoder().encode([GoalPause(start: now.addingTimeInterval(-20 * 86400), days: 5,
                                                                    reason: .ill)]),
            ExportKeys.intention: try! JSONEncoder().encode(RowingIntention(days: [.monday, .thursday], hour: 7,
                                                                            cue: .morning, remindersOn: true)),
            ExportKeys.reminderLog: try! JSONEncoder().encode([now.addingTimeInterval(-3 * 86400)]),
            ExportKeys.onlineRacesMine: ["race-abc"],
        ]
    }

    static func input(options: ExportOptions = ExportOptions(), records: [WorkoutRecord] = records,
                      broken: Set<UUID> = []) -> ExportInput {
        let byId = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        let book = RaceRankingBook(entries: [
            RaceRecordEntry(raceId: "t-1", tournamentId: "cup", courseId: "rotsee", date: now.timeIntervalSince1970 - 5 * 86400,
                            target: .distance(1000), participantId: "me", displayName: "Alex", country: "CH",
                            isVirtual: false, place: 2, fieldSize: 8, time: 210.4, distance: 1000, finished: true),
            RaceRecordEntry(raceId: "t-1", tournamentId: "cup", courseId: "rotsee", date: now.timeIntervalSince1970 - 5 * 86400,
                            target: .distance(1000), participantId: "v-17", displayName: "Virtual Anna", country: nil,
                            isVirtual: true, place: 1, fieldSize: 8, time: 205, distance: 1000, finished: true),
        ])
        return ExportInput(
            app: ExportApp(version: "1.0", build: "42", edition: "basic", language: "de"), options: options, now: now,
            timeZone: tz, values: ExportStoredValues(dictionary: defaults), thresholdProfile: thresholdProfile,
            rower: RowerProfile(displayName: "Alex", nationality: "CH"), program: program,
            programTitles: ["plan-2k-8w": "2000 m in 8 Wochen"], plans: [], rankingBook: book,
            courses: [ExportCourses.Course(id: "rotsee", title: "Rotsee", bundled: true, version: nil)],
            workouts: records.map { ExportWorkoutRef(id: $0.id, start: $0.header.startDate) },
            loadWorkout: { broken.contains($0) ? nil : byId[$0] })
    }

    // MARK: ZIP lesen (für die Prüfung)

    struct ZipEntry {
        var name: String
        var method: UInt16
        var crc: UInt32
        var data: Data
    }

    static func readZip(_ url: URL) throws -> [ZipEntry] {
        let z = try Data(contentsOf: url)
        func u16(_ o: Int) -> Int { Int(z[z.startIndex + o]) | Int(z[z.startIndex + o + 1]) << 8 }
        func u32(_ o: Int) -> Int { u16(o) | u16(o + 2) << 16 }
        let eocd = z.count - 22
        XCTAssertEqual(u32(eocd), 0x0605_4B50)
        let count = u16(eocd + 10)
        var p = u32(eocd + 16)
        var out: [ZipEntry] = []
        for _ in 0..<count {
            XCTAssertEqual(u32(p), 0x0201_4B50)
            let method = UInt16(u16(p + 10)), crc = UInt32(u32(p + 16)), csize = u32(p + 20), size = u32(p + 24)
            let nlen = u16(p + 28), xlen = u16(p + 30), clen = u16(p + 32), local = u32(p + 42)
            let name = String(decoding: z[(z.startIndex + p + 46)..<(z.startIndex + p + 46 + nlen)], as: UTF8.self)
            XCTAssertEqual(u32(local), 0x0403_4B50)
            let start = local + 30 + u16(local + 26) + u16(local + 28)
            var data = Data(z[(z.startIndex + start)..<(z.startIndex + start + csize)])
            if method == 8 {
                #if canImport(Compression)
                data = try (data as NSData).decompressed(using: .zlib) as Data
                #else
                XCTFail("Deflate ohne Compression-Framework")
                #endif
            }
            XCTAssertEqual(data.count, size, name)
            XCTAssertEqual(CRC32.checksum(data), crc, name)
            out.append(ZipEntry(name: name, method: method, crc: crc, data: data))
            p += 46 + nlen + xlen + clen
        }
        return out
    }

    func tempURL(_ name: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)-\(name)")
    }

    // MARK: ZIP

    func testCRC32KnownValue() {
        XCTAssertEqual(CRC32.checksum(Data("123456789".utf8)), 0xCBF4_3926)
        XCTAssertEqual(CRC32.checksum(Data()), 0)
    }

    func testZipRoundTrip() throws {
        let url = tempURL("t.zip")
        defer { try? FileManager.default.removeItem(at: url) }
        let big = Data(String(repeating: "time_s,distance_m,power_w\n1.0,4.1,181\n", count: 2000).utf8)
        let zip = try ZipWriter(url: url, date: Self.now, timeZone: Self.tz)
        try zip.add(name: "README.md", data: Data("# Hallo Grüsse\n".utf8))
        try zip.add(name: "workouts/a.csv", data: big)
        try zip.add(name: "empty.txt", data: Data())
        XCTAssertThrowsError(try zip.add(name: "README.md", data: Data()))
        XCTAssertThrowsError(try zip.add(name: "../evil", data: Data()))
        try zip.finish()
        let entries = try Self.readZip(url)
        XCTAssertEqual(entries.map(\.name), ["README.md", "workouts/a.csv", "empty.txt"])
        XCTAssertEqual(String(decoding: entries[0].data, as: UTF8.self), "# Hallo Grüsse\n")
        XCTAssertEqual(entries[1].data, big)
        XCTAssertEqual(entries[2].data.count, 0)
        if ZipWriter.deflateAvailable { XCTAssertEqual(entries[1].method, 8) } else { XCTAssertEqual(entries[1].method, 0) }
    }

    // MARK: Transferobjekte

    func testWorkoutDTOFromRecord() throws {
        let r = Self.records[1]
        let ctx = ExportBuilder.WorkoutContext(timeZone: Self.tz, includeSamples: true, plans: [], thresholdW: 205,
                                               zones: HeartRateZones(maxHR: 188, restHR: 52),
                                               heart: HeartProfile(maxHR: 188, maxHRSource: "measured", restHR: 52),
                                               heartRateMetricsOff: false, bodyMassKg: 78)
        let w = ExportBuilder.workout(r, context: ctx, efforts: BestEffortFinder.find(samples: r.samples),
                                      samplesFile: "workouts/x.csv", tcxFile: nil)
        XCTAssertEqual(w.id, Self.intervalId.uuidString)
        XCTAssertEqual(w.origin, "real")
        XCTAssertEqual(w.localDate, "2026-11-27")
        XCTAssertEqual(w.workoutPlan, ExportWorkout.Plan(id: "intervalle-2x100s", name: "2 × 100 s"))
        XCTAssertEqual(w.phases.map(\.kind), ["warmup", "work", "rest", "work"])
        XCTAssertEqual(w.phases[1].distance_m, 400)
        XCTAssertNil(w.phases[2].averagePace_s_per_500m)
        XCTAssertEqual(w.effort?.appEstimate, 8)
        XCTAssertNil(w.effort?.userRating)
        XCTAssertEqual(w.sampleCount, r.samples.count)
        XCTAssertEqual(w.samples?.count, r.samples.count)
        // Pause: Schlagzahl 0, Tempo unbekannt
        let pause = try XCTUnwrap(w.samples?.first { $0.strokeRate_spm == 0 })
        XCTAssertNil(pause.pace_s_per_500m)
        XCTAssertEqual(pause.power_w, 0)
        XCTAssertEqual(w.summary.activeEnergySource, "recorded")
        XCTAssertEqual(w.summary.heartRateZones_s?["zone0"], 60)
        XCTAssertEqual(w.summary.heartRateZones_s?.count, 6)
        let m = try XCTUnwrap(w.metrics)
        XCTAssertEqual(m.threshold_w, 205)
        XCTAssertNotNil(m.weightedPower_w)
        XCTAssertNotNil(m.loadPoints)
        XCTAssertEqual(m.unavailable["decoupling_pct"], "tooShort")
        XCTAssertEqual(m.bestEfforts["500m"].map { $0 > 0 }, true)
        XCTAssertEqual(w.rrIntervals_s, [0.41, 0.42, 0.405])

        // ohne Sekundenwerte
        var c2 = ctx
        c2.includeSamples = false
        let w2 = ExportBuilder.workout(r, context: c2, efforts: [:], samplesFile: nil, tcxFile: nil)
        XCTAssertNil(w2.samples)
        XCTAssertNil(w2.rrIntervals_s)
        XCTAssertEqual(w2.sampleCount, r.samples.count)
    }

    func testUnreliableHeartRateHidesHeartRateMetrics() throws {
        let r = Self.record(daysAgo: 1, segs: [Seg(secs: 1300, power: 170, hr: 140)], unreliable: true)
        let ctx = ExportBuilder.WorkoutContext(timeZone: Self.tz, includeSamples: false, plans: [], thresholdW: 200,
                                               zones: HeartRateZones(maxHR: 188, restHR: 52), heart: HeartProfile(),
                                               heartRateMetricsOff: false, bodyMassKg: nil)
        let w = ExportBuilder.workout(r, context: ctx, efforts: [:], samplesFile: nil, tcxFile: nil)
        XCTAssertTrue(w.heartRateUnreliable)
        XCTAssertEqual(w.heartRateCheck, "flaggedDuringRow")
        XCTAssertNil(w.metrics?.efficiency_w_per_bpm)
        XCTAssertEqual(w.metrics?.unavailable["efficiency_w_per_bpm"], "heartRateUnreliable")
        XCTAssertNotNil(w.metrics?.weightedPower_w)
    }

    func testSettingsDefaultsAndExplicit() {
        let empty = ExportBuilder.settings(values: ExportStoredValues(dictionary: [:]))
        XCTAssertEqual(empty.training.coachStyle, "motivating")
        XCTAssertEqual(empty.training.autoPauseAfter_s, 6)
        XCTAssertTrue(empty.training.spokenCues)
        XCTAssertEqual(empty.motivation.weeklyGoalRides, 3)
        XCTAssertEqual(empty.motivation.weeklyGoalMinutes, 90)
        XCTAssertEqual(empty.display.sunPosition, "summerAfternoon")
        XCTAssertEqual(empty.devices.rowingMachineKind, "pm5")
        XCTAssertFalse(empty.devices.rowingMachinePaired)
        XCTAssertEqual(empty.explicitlySet, [])

        let s = ExportBuilder.settings(values: ExportStoredValues(dictionary: Self.defaults))
        XCTAssertEqual(s.training.coachStyle, "cox")
        XCTAssertEqual(s.training.autoPauseAfter_s, 8)
        XCTAssertTrue(s.display.showWattsInsteadOfPace)
        XCTAssertEqual(s.motivation.weeklyGoalRides, 4)
        XCTAssertEqual(s.motivation.goalPauses.first?.reason, "ill")
        XCTAssertEqual(s.motivation.rowingIntention?.weekdays, ["monday", "thursday"])
        XCTAssertEqual(s.motivation.rowingIntention?.cue, "morning")
        XCTAssertEqual(s.motivation.remindersDeliveredAt.count, 1)
        XCTAssertTrue(s.devices.rowingMachinePaired)
        XCTAssertFalse(s.devices.heartRateStrapPaired)
        XCTAssertNotNil(s.app.thresholdRetestCardsDismissedAt["reentry"])
        XCTAssertTrue(s.explicitlySet.contains("training.coachStyle"))
        XCTAssertTrue(s.explicitlySet.contains("motivation.goalPauses"))
        XCTAssertFalse(s.explicitlySet.contains("training.spokenCues"))
    }

    func testProfileAndZones() {
        let p = ExportBuilder.profile(values: ExportStoredValues(dictionary: Self.defaults),
                                      threshold: Self.thresholdProfile, rower: RowerProfile(displayName: "Alex"), now: Self.now)
        XCTAssertEqual(p.maxHeartRate_bpm, 188)
        XCTAssertEqual(p.maxHeartRateSource, "measured")
        XCTAssertEqual(p.restHeartRate_bpm, 52)
        XCTAssertEqual(p.birthYear, 1975)
        XCTAssertEqual(p.bodyWeight_kg, 78.5)
        XCTAssertEqual(p.best2k_s, 430)
        XCTAssertFalse(p.best2kIsDefault)
        XCTAssertEqual(p.heartRateZones.model, "lthr")
        XCTAssertEqual(p.heartRateZones.zones.count, 5)
        XCTAssertNil(p.heartRateZones.zones.last?.upperBound_bpm)

        let d = ExportBuilder.profile(values: ExportStoredValues(dictionary: [:]), threshold: nil, rower: RowerProfile(),
                                      now: Self.now)
        XCTAssertEqual(d.maxHeartRateSource, "default")
        XCTAssertEqual(d.maxHeartRate_bpm, 185)
        XCTAssertTrue(d.restHeartRateIsDefault)
        XCTAssertTrue(d.best2kIsDefault)
        XCTAssertNil(d.bodyWeight_kg)
    }

    func testRacesExportOnlyOwnResults() {
        let r = ExportBuilder.races(book: Self.input().rankingBook, myOnlineRaceIds: ["x"])
        XCTAssertEqual(r.results.count, 1)
        XCTAssertEqual(r.results.first?.place, 2)
        XCTAssertEqual(r.results.first?.targetDistance_m, 1000)
        XCTAssertEqual(r.myOnlineRaceIds, ["x"])
    }

    // MARK: CSV, TCX

    func testSampleCSV() {
        let r = Self.records[1]
        let csv = ExportCSV.samples(r, timeZone: Self.tz)
        let lines = csv.split(separator: "\n", omittingEmptySubsequences: false)
        XCTAssertEqual(lines.first.map(String.init), ExportCSV.sampleColumns.joined(separator: ","))
        XCTAssertEqual(lines.count, r.samples.count + 2) // Kopf + Zeilen + leeres Ende
        XCTAssertEqual(lines.last, "")
        let first = lines[1].split(separator: ",", omittingEmptySubsequences: false)
        XCTAssertEqual(first.count, ExportCSV.sampleColumns.count)
        XCTAssertTrue(first[0].hasPrefix("2026-11-27T"))
        XCTAssertTrue(first[0].hasSuffix("+01:00"))
        XCTAssertEqual(first[1], "0")
        XCTAssertEqual(first[7], "0")
        XCTAssertEqual(first[8], "warmup")
        XCTAssertFalse(csv.contains(";"))
        // Pause (Sekunde 430): Schlagzahl 0, Tempo leer, Phase rest
        let pause = lines[431].split(separator: ",", omittingEmptySubsequences: false)
        XCTAssertEqual(pause[3], "")
        XCTAssertEqual(pause[5], "0")
        XCTAssertEqual(pause[8], "rest")
        // Dezimaltrenner Punkt
        XCTAssertTrue(lines[2].split(separator: ",")[2].contains(".") || lines[2].split(separator: ",")[2] == "0")
    }

    func testOverviewCSVQuotesTitles() {
        var w = ExportBuilder.workout(Self.records[0], context: .init(timeZone: Self.tz, includeSamples: false, plans: [],
                                                                       thresholdW: nil, zones: HeartRateZones(maxHR: 185, restHR: 55),
                                                                       heart: HeartProfile(), heartRateMetricsOff: false,
                                                                       bodyMassKg: nil),
                                      efforts: [:], samplesFile: nil, tcxFile: nil)
        w.course?.title = "See, \"gross\""
        let csv = ExportCSV.overview([w], timeZone: Self.tz)
        let lines = csv.split(separator: "\n")
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[0], Substring(ExportCSV.overviewColumns.joined(separator: ",")))
        XCTAssertTrue(lines[1].contains("\"See, \"\"gross\"\"\""))
    }

    func testTCXIsWellFormed() throws {
        let r = Self.records[1]
        let tcx = ExportTCX.document(r, activeEnergyKcal: 250)
        XCTAssertTrue(tcx.contains("<Activity Sport=\"Other\">"))
        XCTAssertTrue(tcx.contains("<ns3:Watts>300</ns3:Watts>"))
        XCTAssertTrue(tcx.contains("Z</Time>"))
        let parser = XMLParser(data: Data(tcx.utf8))
        XCTAssertTrue(parser.parse(), parser.parserError.map { "\($0)" } ?? "")
        XCTAssertEqual(tcx.components(separatedBy: "<Trackpoint>").count - 1, r.samples.count)
    }

    // MARK: Rundlauf

    func testPackageRoundTrip() throws {
        let url = tempURL("export.zip")
        defer { try? FileManager.default.removeItem(at: url) }
        var steps: [Double] = []
        let result = try ExportPackager.write(Self.input(), to: url, progress: { steps.append($0) })
        XCTAssertEqual(result.workoutCount, 3) // Simulatorfahrt fehlt
        // Beispiel für docs/export-beispiel und tools/check_export.py
        let keep = FileManager.default.temporaryDirectory.appendingPathComponent("rowcoach-export-test.zip")
        try? FileManager.default.removeItem(at: keep)
        try FileManager.default.copyItem(at: url, to: keep)
        XCTAssertEqual(steps.last, 1)
        XCTAssertEqual(ExportPackager.fileName(now: Self.now, timeZone: Self.tz), "RowCoach-Export-2026-11-28.zip")

        let entries = try Self.readZip(url)
        let names = Set(entries.map(\.name))
        XCTAssertEqual(result.fileCount, entries.count)
        for n in ["README.md", "rowcoach-export.json", "rowcoach-export.schema.json", "workouts.csv"] {
            XCTAssertTrue(names.contains(n), n)
        }
        XCTAssertTrue(names.contains("workouts/2026-11-26_1a2b3c4d.csv"))
        XCTAssertTrue(names.contains("workouts/2026-11-26_1a2b3c4d.tcx"))
        XCTAssertFalse(names.contains { $0.contains("9c0d1e2f") })

        let jsonData = try XCTUnwrap(entries.first { $0.name == "rowcoach-export.json" }?.data)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: jsonData) as? [String: Any])
        XCTAssertEqual(json["format"] as? String, "rowcoach-export")
        XCTAssertEqual(json["formatVersion"] as? Int, 1)
        XCTAssertEqual(json["exportedAt"] as? String, "2026-11-28T18:00:00+01:00")
        let workouts = try XCTUnwrap(json["workouts"] as? [[String: Any]])
        XCTAssertEqual(workouts.map { $0["id"] as? String }, [Self.oldId, Self.steadyId, Self.intervalId].map(\.uuidString))

        // keine Messpunkte verloren: JSON und CSV je Fahrt vollständig und gleich
        let byId = Dictionary(uniqueKeysWithValues: Self.records.map { ($0.id.uuidString, $0) })
        for w in workouts {
            let rec = try XCTUnwrap(byId[w["id"] as? String ?? ""])
            let samples = try XCTUnwrap(w["samples"] as? [[String: Any]])
            XCTAssertEqual(samples.count, rec.samples.count)
            XCTAssertEqual(w["sampleCount"] as? Int, rec.samples.count)
            for (a, b) in zip(samples, rec.samples) {
                XCTAssertEqual(a["power_w"] as? Int, b.power)
                XCTAssertEqual(a["strokeRate_spm"] as? Int, b.strokeRate)
                XCTAssertEqual(a["heartRate_bpm"] as? Int, b.heartRate)
                XCTAssertEqual((a["time_s"] as? Double) ?? -1, b.time, accuracy: 0.005)
                XCTAssertEqual((a["distance_m"] as? Double) ?? -1, b.distance, accuracy: 0.05)
            }
            let file = try XCTUnwrap(w["samplesFile"] as? String)
            let csv = String(decoding: try XCTUnwrap(entries.first { $0.name == file }?.data), as: UTF8.self)
            XCTAssertEqual(csv.split(separator: "\n").count, rec.samples.count + 1)
            let summary = try XCTUnwrap(w["summary"] as? [String: Any])
            XCTAssertEqual((summary["distance_m"] as? Double) ?? 0, rec.summary.distance, accuracy: 0.05)
            XCTAssertEqual((w["splits"] as? [Any])?.count, rec.splits.count)
            XCTAssertEqual((w["phases"] as? [Any])?.count, rec.planPhases?.count ?? 0)
        }

        let overview = try XCTUnwrap(json["overview"] as? [String: Any])
        XCTAssertEqual(overview["workoutCount"] as? Int, 3)
        XCTAssertEqual(overview["workoutsNotExported"] as? Int, 1)
        let best = try XCTUnwrap(json["bestEfforts"] as? [[String: Any]])
        XCTAssertTrue(best.contains { $0["target"] as? String == "2000m" })
        let program = try XCTUnwrap(json["trainingProgram"] as? [String: Any])
        XCTAssertEqual(program["programTitle"] as? String, "2000 m in 8 Wochen")
        XCTAssertEqual((json["races"] as? [String: Any]).flatMap { $0["results"] as? [Any] }?.count, 1)

        let readme = String(decoding: try XCTUnwrap(entries.first { $0.name == "README.md" }?.data), as: UTF8.self)
        XCTAssertTrue(readme.contains("| Workouts | 3 (2025-10-24 to 2026-11-27) |"))
        XCTAssertTrue(readme.contains("Notes for AI assistants"))
        XCTAssertTrue(readme.contains("Kurzfassung (Deutsch)"))
        let overviewCSV = String(decoding: try XCTUnwrap(entries.first { $0.name == "workouts.csv" }?.data), as: UTF8.self)
        XCTAssertEqual(overviewCSV.split(separator: "\n").count, 4)

    }

    func testOptionsFilter() throws {
        let url = tempURL("export.zip")
        defer { try? FileManager.default.removeItem(at: url) }
        let all = try ExportPackager.write(Self.input(options: ExportOptions(includeDemoAndSimulator: true)), to: url)
        XCTAssertEqual(all.workoutCount, 4)
        let year = try ExportPackager.write(Self.input(options: ExportOptions(period: .lastYear)), to: url)
        XCTAssertEqual(year.workoutCount, 2)
        let lean = try ExportPackager.write(Self.input(options: ExportOptions(includeSamples: false)), to: url,
                                            isCancelled: { false })
        XCTAssertEqual(lean.workoutCount, 3)
        let entries = try Self.readZip(url)
        XCTAssertEqual(entries.count, 4) // nur README, JSON, Schema, Übersicht
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: entries.first { $0.name == "rowcoach-export.json" }!.data) as? [String: Any])
        let w = try XCTUnwrap((json["workouts"] as? [[String: Any]])?.first)
        XCTAssertNil(w["samples"])
        XCTAssertNotNil(w["metrics"])
        let broken = try ExportPackager.write(Self.input(broken: [Self.steadyId]), to: url)
        XCTAssertEqual(broken.workoutCount, 2)
        XCTAssertThrowsError(try ExportPackager.write(Self.input(), to: url, isCancelled: { true }))
    }

    // MARK: Schema

    func schema() throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(ExportSchema.json.utf8)) as? [String: Any])
    }

    /// Jedes ausgegebene Feld ist im Schema mit `description` beschrieben, jedes Pflichtfeld des Schemas ist da
    func testSchemaDescribesEveryField() throws {
        let schema = try schema()
        let defs = try XCTUnwrap(schema["$defs"] as? [String: Any])
        func resolve(_ node: [String: Any]) -> [String: Any] {
            guard let ref = node["$ref"] as? String, ref.hasPrefix("#/$defs/") else { return node }
            var merged = (defs[String(ref.dropFirst(8))] as? [String: Any]) ?? [:]
            for (k, v) in node where k != "$ref" { merged[k] = v }
            return resolve(merged)
        }
        var problems: [String] = []
        func walk(_ value: Any, _ node: [String: Any], _ path: String) {
            let n = resolve(node)
            if n["description"] == nil { problems.append("\(path): keine description") }
            if let obj = value as? [String: Any] {
                if let req = n["required"] as? [String] {
                    for k in req where obj[k] == nil { problems.append("\(path).\(k): Pflichtfeld fehlt") }
                }
                let props = n["properties"] as? [String: Any]
                let extra = n["additionalProperties"] as? [String: Any]
                for (k, v) in obj {
                    if let p = props?[k] as? [String: Any] {
                        walk(v, p, "\(path).\(k)")
                    } else if let extra {
                        walk(v, extra.merging(["description": "map value"]) { a, _ in a }, "\(path).\(k)")
                    } else {
                        problems.append("\(path).\(k): nicht im Schema")
                    }
                }
            } else if let arr = value as? [Any], let items = n["items"] as? [String: Any] {
                for (i, v) in arr.prefix(3).enumerated() {
                    walk(v, items.merging(["description": "item"]) { a, _ in a }, "\(path)[\(i)]")
                }
            }
        }
        for options in [ExportOptions(includeDemoAndSimulator: true), ExportOptions(period: .lastYear)] {
            let url = tempURL("s.zip")
            defer { try? FileManager.default.removeItem(at: url) }
            try ExportPackager.write(Self.input(options: options), to: url)
            let data = try XCTUnwrap(try Self.readZip(url).first { $0.name == ExportFormat.jsonFile }?.data)
            walk(try JSONSerialization.jsonObject(with: data), schema, "$")
        }
        XCTAssertEqual(problems, [], problems.joined(separator: "\n"))
    }

    /// Volle Prüfung mit Python (jsonschema, zipfile, csv, XML), falls vorhanden
    func testPythonCheckScript() throws {
        #if os(Linux) || os(macOS)
        let script = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("tools/check_export.py")
        guard FileManager.default.fileExists(atPath: script.path),
              FileManager.default.fileExists(atPath: "/usr/bin/python3") else { throw XCTSkip("python3 fehlt") }
        let url = tempURL("py.zip")
        defer { try? FileManager.default.removeItem(at: url) }
        try ExportPackager.write(Self.input(options: ExportOptions(includeDemoAndSimulator: true)), to: url)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        p.arguments = [script.path, url.path]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        try p.run()
        p.waitUntilExit()
        let out = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        XCTAssertEqual(p.terminationStatus, 0, out)
        #else
        throw XCTSkip("nur Linux/macOS")
        #endif
    }

    func testEveryExportKeyIsKnownOnce() {
        let exported = Set(ExportKeys.exported)
        XCTAssertEqual(exported.count, ExportKeys.exported.count)
        XCTAssertTrue(exported.isDisjoint(with: Set(ExportKeys.omitted.keys)))
    }
}
