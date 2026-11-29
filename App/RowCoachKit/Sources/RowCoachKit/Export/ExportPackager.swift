import Foundation

/// Optionen des Exports (Einstellungen → Daten)
public struct ExportOptions: Equatable, Sendable {
    public enum Period: String, Sendable, CaseIterable {
        case all, lastYear
    }

    public var period: Period
    /// Demo- und Simulatorfahrten (Standard nein)
    public var includeDemoAndSimulator: Bool
    /// Sekundenwerte (Zeitreihe, RR-Intervalle, CSV und TCX je Fahrt; Standard ja)
    public var includeSamples: Bool
    /// TCX je Fahrt (nur mit Sekundenwerten)
    public var includeTCX: Bool

    public init(period: Period = .all, includeDemoAndSimulator: Bool = false, includeSamples: Bool = true,
                includeTCX: Bool = true) {
        self.period = period
        self.includeDemoAndSimulator = includeDemoAndSimulator
        self.includeSamples = includeSamples
        self.includeTCX = includeTCX
    }

    public func periodStart(now: Date) -> Date? {
        switch period {
        case .all: return nil
        case .lastYear: return now.addingTimeInterval(-365 * 86400)
        }
    }

    /// Fahrt im Zeitraum (vor dem Laden, nur nach Startzeit)
    public func inPeriod(_ start: Date, now: Date) -> Bool {
        periodStart(now: now).map { start >= $0 } ?? true
    }

    /// Fahrt nach Herkunft
    public func includes(_ record: WorkoutRecord) -> Bool {
        includeDemoAndSimulator || ExportBuilder.origin(record) == "real"
    }
}

/// Eine Fahrt aus der Liste der App, bevor sie geladen wird
public struct ExportWorkoutRef: Equatable, Sendable {
    public var id: UUID
    public var start: Date

    public init(id: UUID, start: Date) {
        self.id = id
        self.start = start
    }
}

/// Alles, was der Export aus der App braucht
public struct ExportInput {
    public var app: ExportApp
    public var options: ExportOptions
    public var now: Date
    public var timeZone: TimeZone
    public var values: ExportStoredValues
    public var thresholdProfile: ThresholdProfile?
    public var rower: RowerProfile
    public var program: ActiveTrainingProgram?
    /// Trainingsplan-id → Titel
    public var programTitles: [String: String]
    /// Programme (für Namen und Phasenziele der Kennzahlen)
    public var plans: [WorkoutPlan]
    public var rankingBook: RaceRankingBook?
    public var courses: [ExportCourses.Course]
    public var workouts: [ExportWorkoutRef]
    /// Lädt eine Fahrt vollständig (nil = beschädigt); wird je Fahrt einmal aufgerufen
    public var loadWorkout: (UUID) -> WorkoutRecord?

    public init(app: ExportApp, options: ExportOptions, now: Date, timeZone: TimeZone, values: ExportStoredValues,
                thresholdProfile: ThresholdProfile?, rower: RowerProfile, program: ActiveTrainingProgram?,
                programTitles: [String: String], plans: [WorkoutPlan], rankingBook: RaceRankingBook?,
                courses: [ExportCourses.Course], workouts: [ExportWorkoutRef],
                loadWorkout: @escaping (UUID) -> WorkoutRecord?) {
        self.app = app
        self.options = options
        self.now = now
        self.timeZone = timeZone
        self.values = values
        self.thresholdProfile = thresholdProfile
        self.rower = rower
        self.program = program
        self.programTitles = programTitles
        self.plans = plans
        self.rankingBook = rankingBook
        self.courses = courses
        self.workouts = workouts
        self.loadWorkout = loadWorkout
    }
}

public struct ExportResult: Equatable, Sendable {
    public var url: URL
    public var workoutCount: Int
    public var fileCount: Int
    public var byteCount: Int
}

public enum ExportError: Error, Equatable {
    case cancelled
}

/// Schreibt die ZIP-Datei des Exports (Aufbau siehe `ExportReadme`). Liest die Fahrten nacheinander, damit auch
/// hunderte Fahrten mit Zeitreihen nicht gleichzeitig im Speicher liegen.
public enum ExportPackager {
    /// „RowCoach-Export-2026-11-29.zip“
    public static func fileName(now: Date, timeZone: TimeZone) -> String {
        "RowCoach-Export-\(ExportBuilder.localDay(now, timeZone)).zip"
    }

    /// Bewusst nicht exportiert (fest); dazu kommen je nach Optionen weitere Punkte
    public static let fixedOmissions: [ExportOmission] = [
        ExportOmission(item: "Apple Health data",
                       reason: "Workouts written to Apple Health and weight read from it stay in Apple Health; export them there (Health app → profile → Export All Health Data)."),
        ExportOmission(item: "Account credentials, tokens and keys",
                       reason: "Secrets (Firebase sign-in, iCloud tokens, App Check) are never exported."),
        ExportOmission(item: "Sync state (Firebase ledger, iCloud change tokens, device sync id)",
                       reason: "Technical bookkeeping of synchronisation; meaningless outside the app."),
        ExportOmission(item: "Metrics cache (metrics-digests.json)",
                       reason: "Derived data. The per-workout metrics in this export are recomputed from the stored workouts."),
        ExportOmission(item: "Recovery checkpoint of a workout in progress",
                       reason: "Temporary file; an interrupted workout is saved as a normal workout (interrupted = true) on the next start."),
        ExportOmission(item: "3D course packages, maps and images",
                       reason: "Large downloadable assets; only the list of available courses is exported."),
        ExportOmission(item: "Bluetooth identifiers of paired devices",
                       reason: "Only valid on this device; the export says whether a rowing machine or heart-rate strap is paired."),
        ExportOmission(item: "Other participants of races and tournaments",
                       reason: "Names and results of other people (or virtual rowers) are not yours to export; only your own results are included."),
        ExportOmission(item: "Bundled catalogues (courses, training plans, workout programmes, coach phrases)",
                       reason: "Part of the app, not your data; workouts carry the programme id and name."),
        ExportOmission(item: "Test launch arguments and developer settings",
                       reason: "Not user data."),
    ]

    @discardableResult
    public static func write(_ input: ExportInput, to url: URL, progress: (Double) -> Void = { _ in },
                             isCancelled: () -> Bool = { false }) throws -> ExportResult {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent("rowcoach-export-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tmp) }

        let tz = input.timeZone
        let opts = input.options
        let zip = try ZipWriter(url: url, date: input.now, timeZone: tz)
        let partURL = tmp.appendingPathComponent("workouts.part")
        _ = fm.createFile(atPath: partURL.path, contents: nil)
        let part = try FileHandle(forWritingTo: partURL)
        var partOpen = true
        defer { if partOpen { try? part.close() } }

        let threshold = input.thresholdProfile
        let heart = ExportBuilder.heart(values: input.values, threshold: threshold)
        let zones = ExportBuilder.zones(values: input.values, threshold: threshold, now: input.now)
        let context = ExportBuilder.WorkoutContext(
            timeZone: tz, includeSamples: opts.includeSamples, plans: input.plans, thresholdW: threshold?.thresholdW,
            zones: zones.zones, heart: heart, heartRateMetricsOff: input.values.bool(ExportKeys.heartRateOff) ?? false,
            bodyMassKg: input.values.double(ExportKeys.weightKg))
        let plansById = context.plans
        let pretty = ExportBuilder.encoder(timeZone: tz, pretty: true)
        let compact = ExportBuilder.encoder(timeZone: tz, pretty: false)

        var overviewRows: [ExportWorkout] = []
        var digests: [RideDigest] = []
        var notExported = 0, unreadable = 0
        var usedNames = Set<String>()
        let refs = input.workouts.sorted { $0.start < $1.start }
        for (i, ref) in refs.enumerated() {
            if isCancelled() { throw ExportError.cancelled }
            defer { progress(Double(i + 1) / Double(max(refs.count, 1)) * 0.9) }
            guard opts.inPeriod(ref.start, now: input.now) else { notExported += 1; continue }
            guard let record = input.loadWorkout(ref.id) else { unreadable += 1; continue }
            guard opts.includes(record) else { notExported += 1; continue }

            let efforts = BestEffortFinder.find(samples: record.samples)
            let plan = record.header.workoutPlanId.flatMap { plansById[$0] }
            digests.append(RideDigest(session: TrainingSession(record: record, plan: plan), efforts: efforts))

            var base = "\(ExportBuilder.localDay(record.header.startDate, tz))_\(record.id.uuidString.prefix(8).lowercased())"
            if !usedNames.insert(base).inserted {
                base = "\(ExportBuilder.localDay(record.header.startDate, tz))_\(record.id.uuidString.lowercased())"
                usedNames.insert(base)
            }
            let hasSamples = opts.includeSamples && !record.samples.isEmpty
            let csvName = hasSamples ? "\(ExportFormat.workoutsFolder)/\(base).csv" : nil
            let tcxName = hasSamples && opts.includeTCX ? "\(ExportFormat.workoutsFolder)/\(base).tcx" : nil
            var dto = ExportBuilder.workout(record, context: context, efforts: efforts, samplesFile: csvName,
                                            tcxFile: tcxName)
            if let csvName {
                try zip.add(name: csvName, data: Data(ExportCSV.samples(record, timeZone: tz).utf8))
            }
            if let tcxName {
                try zip.add(name: tcxName,
                            data: Data(ExportTCX.document(record, activeEnergyKcal: dto.summary.activeEnergy_kcal).utf8))
            }
            let fragment = try workoutJSON(dto, pretty: pretty, compact: compact)
            try part.write(contentsOf: Data((overviewRows.isEmpty ? "" : ",\n").utf8))
            try part.write(contentsOf: fragment)
            dto.samples = nil
            dto.rrIntervals_s = nil
            overviewRows.append(dto)
        }
        try part.close()
        partOpen = false

        // Kopf und Abschnitte
        var omitted = fixedOmissions
        if !opts.includeSamples {
            omitted.append(ExportOmission(item: "Per-second samples, RR intervals, CSV and TCX files",
                                          reason: "Excluded by the export option 'include per-second values'."))
        }
        if !opts.includeDemoAndSimulator {
            omitted.append(ExportOmission(item: "Demo and simulator workouts",
                                          reason: "Excluded by the export option (default)."))
        }
        if opts.period != .all {
            omitted.append(ExportOmission(item: "Workouts before the export period",
                                          reason: "Export period 'last 12 months'."))
        }
        let planNames = Dictionary(input.plans.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        let head = ExportHead(
            format: ExportFormat.name, formatVersion: ExportFormat.version, exportedAt: input.now,
            timeZone: tz.identifier, app: input.app,
            options: ExportOptionsInfo(period: opts.period.rawValue, periodStart: opts.periodStart(now: input.now),
                                       includesDemoAndSimulator: opts.includeDemoAndSimulator,
                                       includesSamples: opts.includeSamples,
                                       includesTCX: opts.includeSamples && opts.includeTCX),
            units: ExportUnits.table,
            overview: ExportOverview(workoutCount: overviewRows.count, firstWorkoutAt: overviewRows.first?.start,
                                     lastWorkoutAt: overviewRows.last?.start,
                                     totalDistance_m: ExportBuilder.round0(overviewRows.reduce(0) { $0 + $1.summary.distance_m }, 1),
                                     totalActiveDuration_s: ExportBuilder.round0(overviewRows.reduce(0) { $0 + $1.summary.activeDuration_s }, 1),
                                     workoutsNotExported: notExported, unreadableWorkouts: unreadable),
            profile: ExportBuilder.profile(values: input.values, threshold: threshold, rower: input.rower, now: input.now),
            settings: ExportBuilder.settings(values: input.values),
            threshold: threshold.map(ExportBuilder.threshold),
            trainingProgram: input.program.map {
                ExportBuilder.trainingProgram($0, programTitle: input.programTitles[$0.programId], planNames: planNames)
            },
            bestEfforts: ExportBuilder.bestEfforts(digests),
            races: ExportBuilder.races(book: input.rankingBook,
                                       myOnlineRaceIds: input.values.strings(ExportKeys.onlineRacesMine) ?? []),
            courses: ExportCourses(available: input.courses.sorted { $0.id < $1.id }),
            omitted: omitted)

        let jsonURL = tmp.appendingPathComponent(ExportFormat.jsonFile)
        try assembleJSON(head: head, partURL: partURL, to: jsonURL, encoder: pretty)
        if isCancelled() { throw ExportError.cancelled }
        try zip.add(name: ExportFormat.readmeFile, data: Data(ExportReadme.make(head: head, sampleFile: overviewRows.first { $0.samplesFile != nil }?.samplesFile).utf8))
        try zip.add(name: ExportFormat.jsonFile, contentsOf: jsonURL)
        try zip.add(name: ExportFormat.schemaFile, data: Data(ExportSchema.json.utf8))
        try zip.add(name: ExportFormat.overviewFile, data: Data(ExportCSV.overview(overviewRows, timeZone: tz).utf8))
        let files = zip.entryCount
        try zip.finish()
        progress(1)
        let size = (try? fm.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue ?? 0
        return ExportResult(url: url, workoutCount: overviewRows.count, fileCount: files, byteCount: size)
    }

    /// Eine Fahrt als JSON-Abschnitt (eingerückt für das Feld `workouts`); die Sekundenwerte kompakt, ein Messpunkt
    /// je Zeile, damit die Datei lesbar und nicht riesig wird
    static func workoutJSON(_ w: ExportWorkout, pretty: JSONEncoder, compact: JSONEncoder) throws -> Data {
        var head = w
        let samples = w.samples
        head.samples = nil
        var text = String(decoding: try pretty.encode(head), as: UTF8.self)
        if let samples {
            var list = String(decoding: try compact.encode(samples), as: UTF8.self)
            if samples.isEmpty {
                list = "[]"
            } else {
                // Messpunkte sind flache Objekte ohne Texte: „},{“ trennt sicher
                list = "[\n    " + list.dropFirst().dropLast().replacingOccurrences(of: "},{", with: "},\n    {") + "\n  ]"
            }
            if let close = text.lastIndex(of: "}") {
                var body = String(text[..<close])
                while body.last?.isWhitespace == true { body.removeLast() }
                text = body + ",\n  \"samples\" : " + list + "\n}"
            }
        }
        let indented = "    " + text.replacingOccurrences(of: "\n", with: "\n    ")
        return Data(indented.utf8)
    }

    /// Kopf + `"workouts" : [ … ]` in eine Datei; die Fahrten werden aus `partURL` stückweise angehängt
    static func assembleJSON(head: ExportHead, partURL: URL, to url: URL, encoder: JSONEncoder) throws {
        var text = String(decoding: try encoder.encode(head), as: UTF8.self)
        if let close = text.lastIndex(of: "}") {
            text = String(text[..<close])
            while text.last?.isWhitespace == true { text.removeLast() }
        }
        _ = FileManager.default.createFile(atPath: url.path, contents: nil)
        let out = try FileHandle(forWritingTo: url)
        defer { try? out.close() }
        try out.write(contentsOf: Data((text + ",\n  \"workouts\" : [\n").utf8))
        let input = try FileHandle(forReadingFrom: partURL)
        defer { try? input.close() }
        while true {
            let chunk = try input.read(upToCount: 1 << 20) ?? Data()
            if chunk.isEmpty { break }
            try out.write(contentsOf: chunk)
        }
        try out.write(contentsOf: Data("\n  ]\n}\n".utf8))
    }
}
