import Foundation
import Observation
import os
import SwiftData
import RowCoachKit

private let metricsLog = Logger(subsystem: "com.falkue.RowCoach", category: "Metrics")

/// Einstellungen der erweiterten Kennzahlen
enum MetricsSettings {
    /// Puls-Kennzahlen ausschalten (pulssenkende Medikamente, Medizin-Review Befund 9): alle Kennzahlen ohne Puls,
    /// Puls-Drift und Leistung je Herzschlag fallen mit dem Grund „ausgeschaltet“ weg
    static let heartRateOffKey = "metrics.heartRateOff"

    static var heartRateOff: Bool { UserDefaults.standard.bool(forKey: heartRateOffKey) }
}

/// Zwischenspeicher der verdichteten Fahrten für die Kennzahlen (`RideMetricsDigest`, docs/metriken/RECHERCHE.md).
///
/// Wie `HomeModel` die `RideDigest`s: Jede gespeicherte Fahrt wird genau einmal gelesen (eigener `ModelContext` im
/// Hintergrund) und verdichtet; danach rechnen „Kennzahlen“ und „Kennzahlen im Verlauf“ nur noch mit den Digests.
/// Die Digests liegen zusätzlich als JSON im Cache-Ordner, damit ein neuer App-Start die Zeitreihen nicht erneut
/// liest. Neue Fahrten kommen beim nächsten `refresh` dazu, gelöschte fallen weg; ältere `formatVersion`en werden
/// verworfen und neu gebaut. Schwellenabhängiges steht nicht im Digest (wird beim Auswerten gerechnet).
@MainActor
@Observable
final class MetricsDigestStore {
    static let shared = MetricsDigestStore()

    private(set) var digests: [UUID: RideMetricsDigest] = [:]
    /// zählt hoch nach jedem abgeschlossenen `refresh` (für `task(id:)` der Ansichten)
    private(set) var revision = 0
    private(set) var isLoading = false

    @ObservationIgnored private var loadedFromDisk = false
    @ObservationIgnored private var running: Task<Void, Never>?

    init() {}

    var all: [RideMetricsDigest] { Array(digests.values) }

    /// Neue Fahrten lesen und verdichten, gelöschte vergessen. Läuft schon ein Lesen, wartet der Aufruf darauf.
    func refresh(container: ModelContainer) async {
        if let running {
            await running.value
            return
        }
        let task = Task { await self.load(container: container) }
        running = task
        await task.value
        running = nil
    }

    private func load(container: ModelContainer) async {
        isLoading = true
        defer { isLoading = false }
        if !loadedFromDisk {
            let cached = await Task.detached(priority: .userInitiated) { Self.readCache() }.value
            for d in cached where digests[d.id] == nil { digests[d.id] = d }
            loadedFromDisk = true
        }
        let known = Set(digests.keys)
        let plans = PlanLibrary.plans
        let zones = ThresholdSettings.zones().zones
        let loaded = await Task.detached(priority: .userInitiated) {
            Self.loadMissing(container: container, known: known, plans: plans, zones: zones)
        }.value
        var changed = !loaded.fresh.isEmpty
        for (id, d) in loaded.fresh { digests[id] = d }
        for id in Array(digests.keys) where !loaded.existing.contains(id) {
            digests[id] = nil
            changed = true
        }
        if changed {
            let snapshot = Array(digests.values)
            Task.detached(priority: .utility) { Self.writeCache(snapshot) }
        }
        revision += 1
    }

    /// Liest nur die Fahrten, deren Digest fehlt; liefert zusätzlich alle vorhandenen ids (für Löschungen)
    nonisolated static func loadMissing(container: ModelContainer, known: Set<UUID>, plans: [WorkoutPlan],
                                        zones: HeartRateZones) -> (existing: Set<UUID>, fresh: [UUID: RideMetricsDigest]) {
        let context = ModelContext(container)
        let byPlan = Dictionary(plans.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let all = (try? context.fetch(FetchDescriptor<StoredWorkout>())) ?? []
        var existing = Set<UUID>()
        var fresh: [UUID: RideMetricsDigest] = [:]
        for item in all {
            existing.insert(item.id)
            guard !known.contains(item.id), let rec = item.record else { continue }
            let plan = rec.header.workoutPlanId.flatMap { byPlan[$0] }
            fresh[item.id] = RideMetricsDigest(record: rec, zones: zones, plan: plan)
        }
        return (existing, fresh)
    }

    // MARK: Datei

    nonisolated private static var cacheURL: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("metrics-digests.json")
    }

    nonisolated private static func readCache() -> [RideMetricsDigest] {
        guard let url = cacheURL, let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([RideMetricsDigest].self, from: data) else { return [] }
        return list.filter { $0.formatVersion == RideMetricsDigest.currentFormatVersion }
    }

    nonisolated private static func writeCache(_ list: [RideMetricsDigest]) {
        guard let url = cacheURL else { return }
        do {
            try JSONEncoder().encode(list).write(to: url, options: .atomic)
        } catch {
            metricsLog.error("Kennzahlen-Zwischenspeicher nicht geschrieben: \(error.localizedDescription, privacy: .public)")
        }
    }
}
