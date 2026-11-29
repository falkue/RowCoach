import Foundation
import Observation
import os
import SwiftData
import RowCoachKit

private let exportLog = Logger(subsystem: "com.falkue.RowCoach", category: "Export")

/// „Alle Daten exportieren“ (Einstellungen → Daten, docs/EXPORT.md): sammelt die gespeicherten Werte der App und lässt
/// `ExportPackager` (Kit) im Hintergrund die ZIP-Datei schreiben. Rein lokal, ohne Netz. Die Fahrten liest der
/// Hintergrund nacheinander, je Fahrt mit einem kurzlebigen `ModelContext`, damit auch hunderte Fahrten weder den
/// Hauptthread noch den Speicher belasten.
@MainActor
@Observable
final class DataExportModel {
    enum Phase: Equatable {
        case idle
        case running(Double)
        case done(URL, workouts: Int, bytes: Int)
        case failed(String)
    }

    var period: ExportOptions.Period = .all
    var includeDemoAndSimulator = false
    var includeSamples = true
    private(set) var phase: Phase = .idle

    @ObservationIgnored private var worker: Task<ExportResult, Error>?

    var isRunning: Bool {
        if case .running = phase { return true }
        return false
    }

    func start(container: ModelContainer, library: CourseLibrary) {
        guard !isRunning else { return }
        let options = ExportOptions(period: period, includeDemoAndSimulator: includeDemoAndSimulator,
                                    includeSamples: includeSamples, includeTCX: includeSamples)
        let snapshot = Self.snapshot(library: library)
        phase = .running(0)
        let progress: @Sendable (Double) -> Void = { [weak self] p in
            Task { @MainActor in self?.update(progress: p) }
        }
        let work = Task.detached(priority: .userInitiated) {
            try Self.write(snapshot: snapshot, options: options, container: container, progress: progress)
        }
        worker = work
        Task { [weak self] in
            let outcome = await work.result
            guard let self else { return }
            self.worker = nil
            switch outcome {
            case .success(let r):
                exportLog.info("Export: \(r.workoutCount, privacy: .public) Fahrten, \(r.byteCount, privacy: .public) Byte")
                self.phase = .done(r.url, workouts: r.workoutCount, bytes: r.byteCount)
            case .failure(let e) where (e as? ExportError) == ExportError.cancelled || e is CancellationError:
                self.phase = .idle
            case .failure(let e):
                exportLog.error("Export fehlgeschlagen: \(String(describing: e), privacy: .public)")
                self.phase = .failed(e.localizedDescription)
            }
        }
    }

    private func update(progress p: Double) {
        guard case .running = phase else { return }
        phase = .running(p)
    }

    func cancel() {
        worker?.cancel()
    }

    /// Zurück zu den Optionen; die Datei bleibt bis zum nächsten Export im temporären Ordner
    func reset() {
        guard !isRunning else { return }
        phase = .idle
    }

    // MARK: Daten sammeln (Hauptthread, nur kleine Werte)

    /// Was der Hintergrund braucht, als Kopie
    struct Snapshot: @unchecked Sendable {
        var defaults: [String: Any]
        var rankingBook: RaceRankingBook?
        var courses: [ExportCourses.Course]
        var programTitles: [String: String]
        var plans: [WorkoutPlan]
        var app: ExportApp
    }

    private static func snapshot(library: CourseLibrary) -> Snapshot {
        let info = Bundle.main.infoDictionary ?? [:]
        let app = ExportApp(version: info["CFBundleShortVersionString"] as? String ?? "–",
                            build: info["CFBundleVersion"] as? String ?? "–",
                            edition: AppEdition.isFull ? "dev" : "basic", language: AppLanguage.code)
        let courses = library.courses.map {
            ExportCourses.Course(id: $0.id, title: $0.title, bundled: library.bundledIds.contains($0.id),
                                 version: library.installedVersions[$0.id])
        }
        let titles = Dictionary(ProgramLibrary.programs.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        let bookURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("race-rankings.json")
        let book = bookURL.flatMap { try? Data(contentsOf: $0) }.flatMap(RaceRankingBook.decode)
        // nur die Schlüssel der App aus der eigenen Domäne (ohne System- und Startargument-Werte)
        let own = Bundle.main.bundleIdentifier.flatMap { UserDefaults.standard.persistentDomain(forName: $0) } ?? [:]
        var defaults: [String: Any] = [:]
        for key in ExportKeys.exported { if let v = own[key] { defaults[key] = v } }
        return Snapshot(defaults: defaults, rankingBook: book, courses: courses, programTitles: titles,
                        plans: PlanLibrary.plans, app: app)
    }

    // MARK: Schreiben (Hintergrund)

    nonisolated private static func write(snapshot: Snapshot, options: ExportOptions, container: ModelContainer,
                                          progress: @escaping @Sendable (Double) -> Void) throws -> ExportResult {
        let list = ModelContext(container)
        var descriptor = FetchDescriptor<StoredWorkout>(sortBy: [SortDescriptor(\.startDate)])
        descriptor.propertiesToFetch = [\.id, \.startDate]
        let refs = ((try? list.fetch(descriptor)) ?? []).map { ExportWorkoutRef(id: $0.id, start: $0.startDate) }
        let values = ExportStoredValues(dictionary: snapshot.defaults)
        let now = Date()
        let tz = TimeZone.current
        let input = ExportInput(
            app: snapshot.app, options: options, now: now, timeZone: tz, values: values,
            thresholdProfile: ThresholdProfile.decode(values.data(ExportKeys.thresholdProfile)),
            rower: RowerProfile.decode(values.data(ExportKeys.rower)),
            program: values.json(ActiveTrainingProgram.self, ExportKeys.trainingProgram),
            programTitles: snapshot.programTitles, plans: snapshot.plans, rankingBook: snapshot.rankingBook,
            courses: snapshot.courses, workouts: refs,
            loadWorkout: { id in
                // eigener Kontext je Fahrt: die Zeitreihe (externalStorage) wird danach wieder freigegeben
                autoreleasepool {
                    let context = ModelContext(container)
                    var one = FetchDescriptor<StoredWorkout>(predicate: #Predicate { $0.id == id })
                    one.fetchLimit = 1
                    return (try? context.fetch(one))?.first?.record
                }
            })

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Export", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(ExportPackager.fileName(now: now, timeZone: tz))
        do {
            return try ExportPackager.write(input, to: url, progress: progress, isCancelled: { Task.isCancelled })
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
    }
}
