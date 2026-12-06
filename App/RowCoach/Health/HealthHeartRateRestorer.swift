import Foundation
import os
import RowCoachKit

private let restoreLog = Logger(subsystem: "com.falkue.RowCoach", category: "Health")

/// Trägt in Fahrten ohne Puls (von einem anderen Gerät über iCloud, dort nach Apple Health geschrieben) den Puls aus
/// Apple Health dieses Geräts nach – nur lokal, nie in iCloud (AppSyncStore.ride(id:) entfernt Gesundheitsdaten).
/// Auslöser: App-Start, Rückkehr in den Vordergrund, neue Fahrten aus iCloud (SyncNotifications.ridesApplied).
@MainActor
final class HealthHeartRateRestorer {
    static let maxPerRun = 30
    /// Fahrten, die so alt sind, versucht er nach `maxAttempts` erfolglosen Versuchen nicht mehr
    static let giveUpAfterDays: Double = 3
    static let maxAttempts = 3
    /// Mindestabstand zwischen zwei Versuchen für dieselbe Fahrt (Health gleicht zwischen Geräten mit Verzögerung ab)
    static let retryInterval: TimeInterval = 30 * 60
    private static let attemptsKey = "health.hrRestore.attempts"

    private let health: HealthService
    private let store: WorkoutStore
    private let defaults: UserDefaults
    private var running = false
    private var observer: NSObjectProtocol?

    init(health: HealthService, store: WorkoutStore, defaults: UserDefaults = .standard) {
        self.health = health
        self.store = store
        self.defaults = defaults
        observer = NotificationCenter.default.addObserver(forName: SyncNotifications.ridesApplied, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in await self?.run() }
        }
    }

    /// Ein Durchgang; gibt die Zahl der ergänzten Fahrten zurück
    @discardableResult
    func run() async -> Int {
        guard !running else { return 0 }
        running = true
        defer { running = false }
        health.refreshStatus()
        guard health.status == .authorized else { return 0 }
        let now = Date().timeIntervalSince1970
        var attempts = defaults.dictionary(forKey: Self.attemptsKey) as? [String: [Double]] ?? [:]
        // Erst über die Listenfelder vorfiltern (kein JSON dekodieren); needsHeartRateFromHealth prüft dann die Fahrt selbst
        let items = store.items(since: .distantPast).filter { !$0.simulated && $0.averageHeartRate == nil }
        let candidates = items.filter { item in
            let id = item.id.uuidString
            guard let a = attempts[id], a.count >= 2 else { return true }
            if now - a[1] < Self.retryInterval { return false }
            let age = now - item.startDate.timeIntervalSince1970
            if a[0] >= Double(Self.maxAttempts) && age > Self.giveUpAfterDays * 24 * 60 * 60 { return false }
            return true
        }.prefix(Self.maxPerRun)
        var tried = 0
        var added = 0
        for item in candidates {
            guard let record = item.record, record.needsHeartRateFromHealth else { continue }
            tried += 1
            let points = await health.heartRates(for: record)
            var didAdd = false
            if let points, let merged = record.mergingHeartRates(points, zones: TrainingSettings.zones) {
                store.updateRecord(item, merged)
                attempts.removeValue(forKey: item.id.uuidString)
                added += 1
                didAdd = true
            }
            if !didAdd {
                let id = item.id.uuidString
                var a = attempts[id] ?? [0, 0]
                a[0] += 1
                a[1] = now
                attempts[id] = a
            }
        }
        defaults.set(attempts, forKey: Self.attemptsKey)
        if tried > 0 {
            restoreLog.info("Puls aus Health nachgetragen: \(added, privacy: .public) von \(tried, privacy: .public) Fahrten")
        }
        return added
    }
}
