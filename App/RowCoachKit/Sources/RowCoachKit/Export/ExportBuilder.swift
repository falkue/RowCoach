import Foundation

/// Baut die Export-Transferobjekte (`ExportModels`) aus den gespeicherten Daten der App. Reine Abbildung ohne
/// Seiteneffekte; die App liefert die Werte (UserDefaults über `ExportStoredValues`, Fahrten, Schwellenprofil, Plan).
public enum ExportBuilder {
    // MARK: Runden

    /// auf `digits` Nachkommastellen; nicht endliche Werte → nil
    static func round(_ x: Double?, _ digits: Int) -> Double? {
        guard let x, x.isFinite else { return nil }
        let f = pow(10, Double(digits))
        return (x * f).rounded() / f
    }

    static func round0(_ x: Double, _ digits: Int) -> Double { round(x, digits) ?? 0 }

    /// Tempo: 0 und nicht endlich heisst „unbekannt“
    static func pace(_ x: Double?) -> Double? {
        guard let x, x.isFinite, x > 0 else { return nil }
        return round(x, 2)
    }

    // MARK: JSON

    /// ISO 8601 mit Zeitzonenversatz („2026-11-29T14:03:00+01:00“)
    public static func dateFormatter(_ timeZone: TimeZone) -> ISO8601DateFormatter {
        let f = ISO8601DateFormatter()
        f.timeZone = timeZone
        f.formatOptions = [.withInternetDateTime]
        return f
    }

    public static func encoder(timeZone: TimeZone, pretty: Bool) -> JSONEncoder {
        let e = JSONEncoder()
        // sortierte Schlüssel: gleiche Ausgabe auf allen Plattformen (Linux behält die Reihenfolge der Felder nicht)
        e.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            : [.sortedKeys, .withoutEscapingSlashes]
        let f = dateFormatter(timeZone)
        e.dateEncodingStrategy = .custom { date, enc in
            var c = enc.singleValueContainer()
            try c.encode(f.string(from: date))
        }
        return e
    }

    static func localDay(_ date: Date, _ timeZone: TimeZone) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: Profil

    /// Pulsprofil wie in der App: Maximal- und Ruhepuls aus den Profilfeldern, der Rest aus dem Schwellenprofil
    public static func heart(values: ExportStoredValues, threshold: ThresholdProfile?) -> HeartProfile {
        var h = threshold?.heart ?? HeartProfile()
        if let m = values.int(ExportKeys.maxHR), m > 0 { h.maxHR = m }
        if let r = values.int(ExportKeys.restHR), r > 0 { h.restHR = r }
        return h
    }

    public static func preferredHeartModel(values: ExportStoredValues) -> HeartRateZones.ModelKind? {
        values.string(ExportKeys.heartModel).flatMap(HeartRateZones.ModelKind.init(rawValue:))
    }

    public static func zones(values: ExportStoredValues, threshold: ThresholdProfile?, now: Date)
        -> (zones: HeartRateZones, source: TrainingZones.HeartModelSource) {
        TrainingZones.heartZones(heart(values: values, threshold: threshold), now: now,
                                 preferred: preferredHeartModel(values: values))
    }

    public static func profile(values: ExportStoredValues, threshold: ThresholdProfile?, rower: RowerProfile,
                               now: Date) -> ExportProfile {
        let h = heart(values: values, threshold: threshold)
        let maxStored = values.int(ExportKeys.maxHR).flatMap { $0 > 0 ? $0 : nil }
        let restStored = values.int(ExportKeys.restHR).flatMap { $0 > 0 ? $0 : nil }
        let best = values.double(ExportKeys.best2k).flatMap { $0 > 0 ? $0 : nil }
        let z = zones(values: values, threshold: threshold, now: now)
        let bounds = (1...HeartRateZones.count).map { i in
            ExportZoneBound(zone: i, lowerBound_bpm: z.zones.lowerBound(zone: i),
                            upperBound_bpm: i < HeartRateZones.count ? z.zones.lowerBound(zone: i + 1) - 1 : nil)
        }
        let a = rower.appearance
        let best2k = best ?? PaceTargets.defaultBest2k
        return ExportProfile(
            maxHeartRate_bpm: maxStored ?? h.maxHR ?? 185,
            maxHeartRateSource: maxStored != nil ? (h.maxHRSource ?? "manual") : (h.maxHR != nil ? (h.maxHRSource ?? "manual") : "default"),
            restHeartRate_bpm: restStored ?? h.restHR ?? 55,
            restHeartRateIsDefault: restStored == nil && h.restHR == nil,
            thresholdHeartRate_bpm: h.lthr, thresholdHeartRateSource: h.lthrSource, thresholdHeartRateDate: h.lthrDate,
            birthYear: h.birthYear,
            bodyWeight_kg: round(values.double(ExportKeys.weightKg), 1),
            bodyWeightValidFrom: values.date(ExportKeys.weightAsOf),
            bodyWeightFromAppleHealth: values.bool(ExportKeys.weightFromHealth) ?? true,
            bodyWeightAppleHealthMeasuredAt: values.date(ExportKeys.weightHealthDate),
            best2k_s: round0(best2k, 1), best2kIsDefault: best == nil,
            best2kPace_s_per_500m: round0(PaceTargets.basePace500(best2k: best2k), 2),
            displayName: rower.displayName, nationality: rower.nationality,
            appearance: ExportAppearance(characterId: a.characterId, skinToneId: a.skinToneId, hairColorId: a.hairColorId,
                                         shirtColorId: a.shirtColorId, hairStyle: a.hairStyle, build: a.build,
                                         heightScale: a.heightScale, shirtStyle: a.shirtStyle, legStyle: a.legStyle,
                                         beard: a.beard, accessories: a.accessories, boatStyleId: a.boatStyleId,
                                         flagOnShirt: a.flagOnShirt, flagOnBoat: a.flagOnBoat),
            heartRateZones: ExportHeartRateZones(model: z.zones.model.rawValue, basis: z.source.rawValue,
                                                 preferredModel: preferredHeartModel(values: values)?.rawValue,
                                                 zones: bounds))
    }

    // MARK: Einstellungen

    public static func settings(values v: ExportStoredValues) -> ExportSettings {
        typealias K = ExportKeys
        let pauses = (v.json([GoalPause].self, K.pauses) ?? []).map {
            ExportSettings.Motivation.GoalPause(id: $0.id.uuidString, start: $0.start, end: $0.end, reason: $0.reason.rawValue)
        }
        let intention = v.json(RowingIntention.self, K.intention).map {
            ExportSettings.Motivation.Intention(weekdays: $0.days.sorted().map(weekdayName), hour: $0.hour,
                                                minute: $0.minute, cue: $0.cue.rawValue, obstaclePlan: $0.obstaclePlan,
                                                usePlanDays: $0.usePlanDays, remindersOn: $0.remindersOn)
        }
        var retest: [String: Date] = [:]
        for (k, raw) in v.dictionary(K.retestDismissed) ?? [:] {
            let t = (raw as? Double) ?? (raw as? Int).map(Double.init) ?? (raw as? NSNumber)?.doubleValue
            if let t, t > 0 { retest[k] = Date(timeIntervalSince1970: t) }
        }
        let paceLine = v.double(K.paceLinePace) ?? 0
        let paths: [(String, String)] = [
            (K.spokenCues, "training.spokenCues"), (K.countdownSound, "training.countdownSound"),
            (K.coachStyle, "training.coachStyle"), (K.coachFrequency, "training.coachFrequency"),
            (K.pauseAfter, "training.autoPauseAfter_s"), (K.paceLineEnabled, "training.paceLineEnabled"),
            (K.paceLinePace, "training.paceLineTarget_s_per_500m"),
            (K.sun, "display.sunPosition"), (K.targetsInWatts, "display.showWattsInsteadOfPace"),
            (K.sceneQuality, "display.sceneQuality"), (K.trafficEnabled, "display.otherBoats"),
            (K.trafficDensity, "display.otherBoatsDensity"), (K.courseFilterCountry, "display.courseFilterCountry"),
            (K.courseFilterShape, "display.courseFilterShape"),
            (K.heartRateOff, "metrics.heartRateMetricsOff"), (K.showSimulated, "metrics.showSimulatorRides"),
            (K.goalKind, "motivation.weeklyGoalKind"), (K.weeklyGoal, "motivation.weeklyGoalRides"),
            (K.goalMinutes, "motivation.weeklyGoalMinutes"), (K.goalSince, "motivation.weeklyGoalSetAt"),
            (K.goalReviewDismissed, "motivation.weeklyGoalReviewDismissedAt"),
            (K.successLines, "motivation.successLines"), (K.milestones, "motivation.milestones"),
            (K.pauses, "motivation.goalPauses"), (K.intention, "motivation.rowingIntention"),
            (K.reminderLog, "motivation.remindersDeliveredAt"),
            (K.onboardingDone, "app.onboardingDone"), (K.profileBannerDismissed, "app.profileBannerDismissed"),
            (K.doctorHintShown, "app.testDoctorHintShown"), (K.virtualInfoSeen, "app.virtualParticipantsInfoSeen"),
            (K.retestDismissed, "app.thresholdRetestCardsDismissedAt"),
            (K.deviceKind, "devices.rowingMachineKind"), (K.devicePM5, "devices.rowingMachinePaired"),
            (K.deviceStrap, "devices.heartRateStrapPaired"),
            (K.iCloudEnabled, "sync.iCloudSyncEnabled"), (K.researchConsent, "sync.researchConsent"),
            (K.researchConsentAt, "sync.researchConsentAt"),
        ]
        let nonEmpty: (String) -> String? = { k in v.string(k).flatMap { $0.isEmpty ? nil : $0 } }
        return ExportSettings(
            training: .init(spokenCues: v.bool(K.spokenCues) ?? true, countdownSound: v.bool(K.countdownSound) ?? true,
                            coachStyle: v.string(K.coachStyle) ?? "motivating",
                            coachFrequency: v.string(K.coachFrequency) ?? "normal",
                            autoPauseAfter_s: v.double(K.pauseAfter) ?? 6,
                            paceLineEnabled: v.bool(K.paceLineEnabled) ?? false,
                            paceLineTarget_s_per_500m: pace(paceLine)),
            display: .init(sunPosition: v.string(K.sun) ?? "summerAfternoon",
                           showWattsInsteadOfPace: v.bool(K.targetsInWatts) ?? false,
                           sceneQuality: v.string(K.sceneQuality) ?? "auto",
                           otherBoats: v.bool(K.trafficEnabled) ?? true,
                           otherBoatsDensity: v.string(K.trafficDensity) ?? "normal",
                           courseFilterCountry: nonEmpty(K.courseFilterCountry),
                           courseFilterShape: nonEmpty(K.courseFilterShape)),
            metrics: .init(heartRateMetricsOff: v.bool(K.heartRateOff) ?? false,
                           showSimulatorRides: v.bool(K.showSimulated) ?? false),
            motivation: .init(weeklyGoalKind: v.string(K.goalKind) ?? "rides", weeklyGoalRides: v.int(K.weeklyGoal) ?? 3,
                              weeklyGoalMinutes: v.int(K.goalMinutes) ?? 90, weeklyGoalSetAt: v.date(K.goalSince),
                              weeklyGoalReviewDismissedAt: v.date(K.goalReviewDismissed),
                              successLines: v.bool(K.successLines) ?? true, milestones: v.bool(K.milestones) ?? true,
                              goalPauses: pauses, rowingIntention: intention,
                              remindersDeliveredAt: (v.json([Date].self, K.reminderLog) ?? []).sorted()),
            app: .init(onboardingDone: v.bool(K.onboardingDone) ?? false,
                       profileBannerDismissed: v.bool(K.profileBannerDismissed) ?? false,
                       testDoctorHintShown: v.bool(K.doctorHintShown) ?? false,
                       virtualParticipantsInfoSeen: v.bool(K.virtualInfoSeen) ?? false,
                       thresholdRetestCardsDismissedAt: retest),
            devices: .init(rowingMachineKind: v.string(K.deviceKind) ?? "pm5",
                           rowingMachinePaired: !(v.string(K.devicePM5) ?? "").isEmpty,
                           heartRateStrapPaired: !(v.string(K.deviceStrap) ?? "").isEmpty),
            sync: .init(iCloudSyncEnabled: v.bool(K.iCloudEnabled) ?? false,
                        researchConsent: v.bool(K.researchConsent) ?? false,
                        researchConsentAt: v.date(K.researchConsentAt)),
            explicitlySet: paths.filter { v.has($0.0) }.map(\.1).sorted())
    }

    static func weekdayName(_ d: Weekday) -> String {
        switch d {
        case .monday: return "monday"
        case .tuesday: return "tuesday"
        case .wednesday: return "wednesday"
        case .thursday: return "thursday"
        case .friday: return "friday"
        case .saturday: return "saturday"
        case .sunday: return "sunday"
        }
    }

    // MARK: Schwelle

    public static func threshold(_ p: ThresholdProfile) -> ExportThreshold {
        let estimates = p.estimates.map(estimate)
        let active = p.active.map(estimate)
        return ExportThreshold(
            active: active, activeIsDefault: p.active?.details["default"] == 1,
            equivalent2k_s: round(p.mirrorBest2k, 1), exponentB: round0(p.exponentB, 4),
            exponentBSource: p.exponentBSource, rampFactor: round0(p.rampFactor, 4), rampStartAdjust: p.rampStartAdjust,
            preferredTest: p.preferredTest, lastRideProposal_w: round(p.lastRideProposalW, 1),
            lastRideProposalAt: p.lastRideProposalDate, rideProposalDeferred_w: round(p.rideProposalDeferredW, 1),
            rideProposalDeferredAt: p.rideProposalDeferredDate, estimates: estimates,
            startSafety: p.healthScreen.map {
                ExportStartSafety(answeredAt: $0.answeredAt, answers: $0.answers, anyYes: $0.anyYes,
                                  medicalClearanceAt: $0.clearanceDate, blocksMaximalTests: $0.blocksMaximalTests)
            })
    }

    static func estimate(_ e: ThresholdEstimate) -> ExportThresholdEstimate {
        var details: [String: Double] = [:]
        for (k, v) in e.details { if let r = round(v, 4) { details[k] = r } }
        return ExportThresholdEstimate(id: e.id.uuidString, source: e.kind, date: e.date, threshold_w: round0(e.powerW, 1),
                                       thresholdPace_s_per_500m: round0(e.pace, 2), uncertainty_pct: round0(e.sigmaPct, 2),
                                       status: e.status, testPlanId: e.planId, workoutId: e.workoutId?.uuidString,
                                       firstOfKind: e.firstOfKind, notes: e.notes, details: details)
    }

    // MARK: Trainingsplan

    public static func trainingProgram(_ a: ActiveTrainingProgram, programTitle: String?,
                                       planNames: [String: String]) -> ExportTrainingProgram {
        ExportTrainingProgram(
            programId: a.programId, programTitle: programTitle, startDate: a.startDate,
            weekdays: a.weekdays.map(weekdayName), allowAnyDay: a.allowAnyDay,
            state: a.isFinished ? "finished" : (a.isPaused ? "paused" : "active"),
            pausedAt: a.pausedAt, autoPaused: a.autoPaused, finishedAt: a.finishedAt,
            paceAdjustment_s_per_500m: round0(a.paceAdjustment, 2), forceDeloadNextWeek: a.forceDeloadNext,
            returnToMainPlan: a.bridge.map { .init(programId: $0.programId, resumeWeek: $0.resumeWeek) },
            pendingReference: a.reference.map {
                .init(best2k_s: round0($0.best2k, 1), previous2k_s: round0($0.previous, 1), planId: $0.planId,
                      workoutId: $0.workoutId?.uuidString, date: $0.date, isWorse: $0.isWorse)
            },
            effortRuleTriggeredAt: a.effortRuleMarks,
            weeks: a.runs.map {
                .init(run: $0.run, programId: $0.programId, week: $0.week, cycle: $0.cycle, start: $0.start, end: $0.end,
                      extendedDays: $0.extendedDays, repeated: $0.repeated, deload: $0.deload,
                      rescheduledHard: $0.rescheduledHard, closed: $0.closed)
            },
            sessions: a.sessions.map { s in
                .init(id: s.id, run: s.run, week: s.week, slot: s.slot, programId: s.programId, workoutPlanId: s.planId,
                      workoutPlanName: planNames[s.planId], originalWorkoutPlanId: s.originalPlanId,
                      intensity: s.intensity.rawValue, originalIntensity: s.originalIntensity.rawValue,
                      optional: s.optional, event: s.event, note: s.note, date: s.date, originalDate: s.originalDate,
                      status: s.status.rawValue, skipReason: s.skipReason?.rawValue, workoutId: s.workoutId?.uuidString,
                      completedAt: s.completedAt, effort: s.effort, workPace_s_per_500m: pace(s.workPace),
                      testEvaluated: s.testEvaluated)
            },
            notices: a.notices.map {
                .init(id: $0.id.uuidString, kind: $0.kind.rawValue, date: $0.date, value: round($0.value, 2), week: $0.week)
            })
    }

    // MARK: Rennen

    public static func races(book: RaceRankingBook?, myOnlineRaceIds: [String], myParticipantId: String = "me")
        -> ExportRaces {
        let mine = (book?.entries ?? []).filter { $0.participantId == myParticipantId }.sorted { $0.date < $1.date }
        return ExportRaces(results: mine.map { e in
            var r = ExportRaces.Result(raceId: e.raceId, tournamentId: e.tournamentId, courseId: e.courseId,
                                       date: Date(timeIntervalSince1970: e.date), targetKind: "distance",
                                       targetDistance_m: nil, targetTime_s: nil, targetPlanId: nil, place: e.place,
                                       fieldSize: e.fieldSize, time_s: round(e.time, 2), distance_m: round0(e.distance, 1),
                                       finished: e.finished)
            switch e.target {
            case .distance(let m): r.targetKind = "distance"; r.targetDistance_m = m
            case .time(let s): r.targetKind = "time"; r.targetTime_s = s
            case .plan(let id): r.targetKind = "plan"; r.targetPlanId = id
            }
            return r
        }, myOnlineRaceIds: myOnlineRaceIds)
    }

    // MARK: Bestmarken

    /// „2000m“, „halfMarathon“, „30min“
    public static func effortName(_ t: EffortTarget) -> String {
        switch t {
        case .distance(let m):
            if m == EffortTarget.halfMarathon { return "halfMarathon" }
            if m == EffortTarget.marathon { return "marathon" }
            return "\(Int(m))m"
        case .time(let s):
            return "\(Int(s / 60))min"
        }
    }

    /// Persönliche Rekorde über die exportierten Fahrten (ohne Simulatorfahrten, wie in der App)
    public static func bestEfforts(_ rides: [RideDigest]) -> [ExportBestEffort] {
        PersonalRecords.best(rides).values.sorted { $0.target < $1.target }.map { r in
            switch r.target {
            case .distance(let m):
                return ExportBestEffort(target: effortName(r.target), kind: "distance", distance_m: m,
                                        time_s: round0(r.value, 1), pace_s_per_500m: round0(r.value / m * 500, 2),
                                        workoutId: r.workoutId.uuidString, date: r.date)
            case .time(let s):
                return ExportBestEffort(target: effortName(r.target), kind: "time", distance_m: round0(r.value, 1),
                                        time_s: s, pace_s_per_500m: r.value > 0 ? round0(s / r.value * 500, 2) : 0,
                                        workoutId: r.workoutId.uuidString, date: r.date)
            }
        }
    }

    // MARK: Fahrten

    /// Was eine Fahrt zum Abbilden braucht
    public struct WorkoutContext {
        public var timeZone: TimeZone
        public var includeSamples: Bool
        public var plans: [String: WorkoutPlan]
        /// aktive Schwelle (W) beim Export; nil ohne Schwelle
        public var thresholdW: Double?
        public var zones: HeartRateZones
        public var heart: HeartProfile
        public var heartRateMetricsOff: Bool
        public var bodyMassKg: Double?

        public init(timeZone: TimeZone, includeSamples: Bool, plans: [WorkoutPlan], thresholdW: Double?,
                    zones: HeartRateZones, heart: HeartProfile, heartRateMetricsOff: Bool, bodyMassKg: Double?) {
            self.timeZone = timeZone
            self.includeSamples = includeSamples
            self.plans = Dictionary(plans.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            self.thresholdW = thresholdW
            self.zones = zones
            self.heart = heart
            self.heartRateMetricsOff = heartRateMetricsOff
            self.bodyMassKg = bodyMassKg
        }
    }

    public static func origin(_ r: WorkoutRecord) -> String {
        r.isDemo ? "demo" : (r.header.device.source == .simulator ? "simulator" : "real")
    }

    static func zoneDict(_ seconds: [Double]?, first: Int) -> [String: Double]? {
        guard let seconds, !seconds.isEmpty else { return nil }
        var out: [String: Double] = [:]
        for (i, s) in seconds.enumerated() { out["zone\(i + first)"] = round0(s, 1) }
        return out
    }

    /// Fahrt → Transferobjekt (mit Kennzahlen; Sekundenwerte nur mit `includeSamples`). `efforts` = Bestmarken der
    /// Fahrt (`BestEffortFinder.find`), damit sie nur einmal gesucht werden.
    public static func workout(_ r: WorkoutRecord, context c: WorkoutContext, efforts: [EffortTarget: Double],
                               samplesFile: String?, tcxFile: String?) -> ExportWorkout {
        let h = r.header, s = r.summary
        let heart = c.heart
        let hasHR = r.samples.contains { ($0.heartRate ?? 0) > 0 }
        let unreliable = r.heartRateIsUnreliable(maxHR: heart.isMaxHRKnown ? heart.maxHR : nil,
                                                 estimatedMaxHR: heart.isMaxHRKnown ? nil : heart.maxHR,
                                                 thresholdW: c.thresholdW)
        let check = r.heartRateUnreliable != nil ? "flaggedDuringRow" : (hasHR ? "checkedAtExport" : "noHeartRate")
        let plan = h.workoutPlanId.flatMap { c.plans[$0] }

        let summary = ExportWorkout.Summary(
            distance_m: round0(s.distance, 1), activeDuration_s: round0(s.activeDuration, 1),
            totalDuration_s: round0(s.totalDuration, 1), averagePace_s_per_500m: pace(s.averagePace),
            averageSpeed_m_per_s: round0(s.averageSpeed, 3), averageStrokeRate_spm: round0(s.averageStrokeRate, 1),
            strokeCount: s.strokeCount, averagePower_w: s.averagePower, maxPower_w: s.maxPower,
            machineCalories_kcal: s.calories,
            activeEnergy_kcal: Int(RowingEnergy.activeKcal(s, bodyMassKg: c.bodyMassKg).rounded()),
            activeEnergySource: s.activeCalories != nil ? "recorded" : "estimatedAtExport",
            averageHeartRate_bpm: s.averageHeartRate, maxHeartRate_bpm: s.maxHeartRate,
            heartRateZones_s: zoneDict(s.heartRateZoneSeconds, first: 0), completedCourse: s.completedCourse,
            pauseCount: s.pauseCount)

        let splits = r.splits.map {
            ExportWorkout.Split(index: $0.index, endDistance_m: round0($0.endDistance, 1), length_m: round0($0.length, 1),
                                duration_s: round0($0.duration, 2), pace_s_per_500m: round0($0.pace, 2),
                                averageStrokeRate_spm: round0($0.averageStrokeRate, 1), averagePower_w: $0.averagePower,
                                averageHeartRate_bpm: $0.averageHeartRate)
        }
        let phases = (r.planPhases ?? []).map {
            ExportWorkout.Phase(index: $0.index, kind: $0.phaseKind.rawValue, label: $0.label,
                                startTime_s: round0($0.startTime, 2), endTime_s: round0($0.endTime, 2),
                                startDistance_m: round0($0.startDistance, 1), endDistance_m: round0($0.endDistance, 1),
                                duration_s: round0($0.duration, 2), distance_m: round0($0.distance, 1),
                                averagePace_s_per_500m: pace($0.averagePace),
                                averageStrokeRate_spm: round($0.averageStrokeRate, 1),
                                averageHeartRate_bpm: $0.averageHeartRate, completed: $0.completed,
                                skipped: $0.skipped ?? false)
        }
        let effort = r.effort.map {
            ExportWorkout.Effort(appEstimate: $0.estimate, appEstimateBasis: $0.estimateBasis, userRating: $0.userScore,
                                 userRatedAt: $0.ratedAt)
        }
        let d = h.device
        return ExportWorkout(
            id: r.id.uuidString, start: h.startDate, end: h.endDate, localDate: localDay(h.startDate, c.timeZone),
            origin: origin(r), interrupted: r.isInterrupted, heartRateUnreliable: hasHR && unreliable,
            heartRateCheck: check,
            course: (h.courseId == nil && h.courseTitle == nil) ? nil
                : .init(id: h.courseId, title: h.courseTitle, length_m: round(h.courseLength, 1)),
            workoutPlan: h.workoutPlanId.map { .init(id: $0, name: h.workoutPlanName ?? plan?.name) },
            paceLineTarget_s_per_500m: pace(h.paceTarget),
            trainingProgramSession: h.trainingProgram.map {
                .init(programId: $0.programId, run: $0.run, week: $0.week, slot: $0.slot)
            },
            race: (h.raceId == nil && h.serverId == nil && h.raceDistance == nil) ? nil
                : .init(raceId: h.raceId, serverId: h.serverId, raceDistance_m: round(h.raceDistance, 1)),
            device: .init(source: d.source.rawValue, machineKind: d.machineKind ?? "pm5", machineName: d.pm5Name,
                          heartRateSensorName: d.heartRateSensorName, heartRateSource: d.heartRateSource),
            appVersion: h.appVersion, summary: summary, splits: splits, phases: phases, effort: effort,
            metrics: metrics(r, context: c, plan: plan, efforts: efforts, hideHeartRate: c.heartRateMetricsOff || (hasHR && unreliable),
                             reason: c.heartRateMetricsOff ? .heartRateDisabled : .heartRateUnreliable),
            sampleCount: r.samples.count, samplesFile: samplesFile, tcxFile: tcxFile,
            rrIntervals_s: c.includeSamples ? r.rrIntervals.map { $0.map { round0($0, 4) } } : nil,
            samples: c.includeSamples ? r.samples.map(sample) : nil)
    }

    static func sample(_ s: WorkoutSample) -> ExportWorkout.Sample {
        ExportWorkout.Sample(time_s: round0(s.time, 2), distance_m: round0(s.distance, 1), pace_s_per_500m: pace(s.pace),
                             power_w: s.power, strokeRate_spm: s.strokeRate,
                             heartRate_bpm: s.heartRate.flatMap { $0 > 0 ? $0 : nil })
    }

    static func metrics(_ r: WorkoutRecord, context c: WorkoutContext, plan: WorkoutPlan?,
                        efforts: [EffortTarget: Double], hideHeartRate: Bool,
                        reason: MetricUnavailable) -> ExportRideMetrics? {
        guard !r.samples.isEmpty else { return nil }
        var m = AdvancedMetrics.compute(record: r, threshold: c.thresholdW, zones: c.zones, plan: plan)
        if hideHeartRate { m = m.withoutHeartRate(reason: reason) }
        var unavailable: [String: String] = [:]
        func note<V>(_ name: String, _ v: MetricValue<V>) {
            if let reason = v.reason { unavailable[name] = reason.rawValue }
        }
        note("weightedPower_w", m.weightedPower)
        note("intensityFactor", m.intensity)
        note("loadPoints", m.loadPoints)
        note("efficiency_w_per_bpm", m.efficiency)
        note("workPerHeartbeat_j", m.workPerHeartbeat)
        note("decoupling_pct", m.decoupling)
        note("variabilityIndex", m.variability)
        note("pacing", m.pacing)
        note("strokes", m.strokes)
        note("powerZones_s", m.powerZoneSeconds)
        note("heartRateZones_s", m.heartRateZoneSeconds)
        note("heartRateRecoveryDrop_bpm", m.recovery)
        note("intervals", m.intervals)
        note("intensityAreas_s", m.intensityAreas)
        var best: [String: Double] = [:]
        for (t, v) in efforts { best[effortName(t)] = round0(v, 1) }
        return ExportRideMetrics(
            threshold_w: round(c.thresholdW, 1), heartRateZoneModel: c.zones.model.rawValue,
            heartRateCoverage_pct: round0(m.heartRateCoverage * 100, 1),
            weightedPower_w: round(m.weightedPower.value, 1), intensityFactor: round(m.intensity.value, 3),
            loadPoints: round(m.loadPoints.value, 1), efficiency_w_per_bpm: round(m.efficiency.value, 3),
            workPerHeartbeat_j: round(m.workPerHeartbeat.value, 1), decoupling_pct: round(m.decoupling.value?.percent, 2),
            variabilityIndex: round(m.variability.value?.variabilityIndex, 3),
            powerVariation_pct: round(m.variability.value?.coefficientOfVariation, 1),
            pacingFirstHalf_s_per_500m: pace(m.pacing.value?.firstHalfPace),
            pacingSecondHalf_s_per_500m: pace(m.pacing.value?.secondHalfPace),
            distancePerStroke_m: round(m.strokes.value?.overall.distancePerStroke, 2),
            workPerStroke_j: round(m.strokes.value?.overall.workPerStroke, 1),
            heartRateRecoveryDrop_bpm: round(m.recovery.value?.meanDrop, 1),
            intervalMeanPower_w: round(m.intervals.value?.meanPower, 1),
            intervalFade_pct: round(m.intervals.value?.fadePercent, 1),
            aerobicComparable: m.isAerobicComparable,
            powerZones_s: m.powerZoneSeconds.value.flatMap { zoneDict($0, first: 1) },
            heartRateZones_s: m.heartRateZoneSeconds.value.flatMap { zoneDict($0, first: 0) },
            intensityAreas_s: m.intensityAreas.value.map {
                ["easy": round0($0.easySeconds, 1), "moderate": round0($0.moderateSeconds, 1), "hard": round0($0.hardSeconds, 1)]
            },
            powerCurve: m.powerCurve.map { .init(duration_s: $0.duration, power_w: round0($0.power, 1)) },
            bestEfforts: best, unavailable: unavailable)
    }
}
