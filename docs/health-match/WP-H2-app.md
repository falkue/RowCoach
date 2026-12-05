# WP-H2: Puls aus Apple Health in synchronisierte Fahrten nachtragen (App, iOS)

## Goal
WP-H1 added `HealthWorkoutMatcher`, `HealthWorkoutCandidate`, `HeartRatePoint`,
`WorkoutRecord.needsHeartRateFromHealth` and `WorkoutRecord.mergingHeartRates(_:zones:tolerance:)` in
`App/RowCoachKit/Sources/RowCoachKit/HealthHeartRateMerge.swift` (read it first). Now the iOS app uses them: rides that
arrived from another device via iCloud (no heart rate) get their heart rate from Apple Health on this device, stored
ONLY locally (SwiftData). Nothing is uploaded: uploads go through `AppSyncStore.ride(id:)`, which strips health data,
and rides are uploaded once (SyncEngine only re-sends effort changes) – do not change any Sync file.

This code cannot be compiled on Linux. Write it very carefully (Swift 6, iOS 18, HealthKit async APIs exactly as already
used in `HealthService.swift`), keep it small, and copy existing patterns. Claude reviews and compiles it on the Mac.

## Design (follow exactly)

### 1. `App/RowCoach/Health/HealthService.swift`
a) Replace the body of `private func matchingWorkout(for record: WorkoutRecord, in workouts: [HKWorkout]) -> HKWorkout?`
   (~line 703) so it uses the matcher, behaviour otherwise the same:
```swift
let candidates = workouts.map(Self.candidate)
guard let best = HealthWorkoutMatcher.bestMatch(for: record, in: candidates) else { return nil }
return workouts.first { $0.uuid.uuidString == best.id }
```
   plus
```swift
private static func candidate(_ w: HKWorkout) -> HealthWorkoutCandidate {
    HealthWorkoutCandidate(id: w.uuid.uuidString, start: w.startDate, end: w.endDate,
                           externalId: w.metadata?[HKMetadataKeyExternalUUID] as? String,
                           recordId: w.metadata?[effortRecordKey] as? String)
}
```
b) New method next to `backfillRoute` (new `// MARK: Puls aus Health für Fahrten anderer Geräte`):
```swift
/// Pulswerte aus Apple Health für eine Fahrt (z. B. auf dem iPad gerudert, hier aus iCloud ohne Puls angekommen).
/// nil: Health nicht verbunden, kein passendes Training von RowCoach oder Abfrage fehlgeschlagen; [] = Training
/// gefunden, aber ohne Puls. Liest nur, schreibt nichts.
func heartRates(for record: WorkoutRecord) async -> [HeartRatePoint]? {
    refreshStatus()
    guard status == .authorized else { return nil }
    let start = record.header.startDate
    var end = record.header.endDate
    if end <= start { end = start.addingTimeInterval(max(record.summary.totalDuration, 1)) }
    do {
        let existing = try await workoutsFromThisApp(overlapping: start.addingTimeInterval(-5 * 60),
                                                     end.addingTimeInterval(5 * 60))
        guard let w = matchingWorkout(for: record, in: existing) else { return nil }
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForObjects(from: HKSource.default()),
            HKQuery.predicateForSamples(withStart: w.startDate.addingTimeInterval(-10),
                                        end: w.endDate.addingTimeInterval(10)),
        ])
        let descriptor = HKSampleQueryDescriptor(predicates: [.quantitySample(type: hrType, predicate: predicate)],
                                                 sortDescriptors: [SortDescriptor(\.startDate)])
        let bpm = HKUnit.count().unitDivided(by: .minute())
        let samples = try await descriptor.result(for: store)
        healthLog.info("Puls aus Health: \(samples.count, privacy: .public) Werte für \(record.id.uuidString, privacy: .public)")
        return samples.map { HeartRatePoint(date: $0.startDate, bpm: Int($0.quantity.doubleValue(for: bpm).rounded())) }
    } catch {
        healthLog.error("Puls aus Health: Abfrage fehlgeschlagen: \(error.localizedDescription, privacy: .public)")
        return nil
    }
}
```

### 2. `App/RowCoach/Storage/WorkoutStore.swift`
In `updateRecord(_:_:)` also set `item.averageHeartRate = record.summary.averageHeartRate` (list field), and update its doc
comment ("… Belastung und Durchschnittspuls …").

### 3. New file `App/RowCoach/Health/HealthHeartRateRestorer.swift`
```swift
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

    init(health: HealthService, store: WorkoutStore, defaults: UserDefaults = .standard)
    // init registers a NotificationCenter observer for SyncNotifications.ridesApplied (queue: .main) that calls
    // `Task { @MainActor in await self?.run() }` (weak self).

    /// Ein Durchgang; gibt die Zahl der ergänzten Fahrten zurück
    @discardableResult
    func run() async -> Int
}
```
`run()`:
- `guard !running else { return 0 }`; `running = true`; `defer { running = false }`.
- `health.refreshStatus()`; `guard health.status == .authorized else { return 0 }`.
- Items: `store.items(since: .distantPast)` (newest first), keep those with `!item.simulated`,
  `item.record?.needsHeartRateFromHealth == true`, and attempt state allowing a try (below); take the first `maxPerRun`.
- Attempts in UserDefaults under `attemptsKey`: `[String: [Double]]` = id → `[count, lastAttemptTimeIntervalSince1970]`.
  Skip if `now - last < retryInterval`; skip if `count >= maxAttempts` and the ride started more than `giveUpAfterDays`
  ago.
- For each: `let points = await health.heartRates(for: record)`; if `let points`,
  `let merged = record.mergingHeartRates(points, zones: TrainingSettings.zones)` → `store.updateRecord(item, merged)`,
  remove the id from attempts, count it; otherwise increase count and set last = now. Save the dictionary once at the
  end. Log `restoreLog.info("Puls aus Health nachgetragen: \(n) von \(tried) Fahrten")` when `tried > 0`.
- Re-fetch nothing else; no UI.

### 4. Wiring `App/RowCoach/App/RowCoachApp.swift`
- New `@State private var hrRestorer: HealthHeartRateRestorer`; in `init()` after `store` exists:
  `let hrRestorer = HealthHeartRateRestorer(health: health, store: store)` and `_hrRestorer = State(initialValue: hrRestorer)`.
- In the `.task { … }` of the WindowGroup, after `await BodyWeightService.shared.refresh(health: health)`:
  `await hrRestorer.run()`.
- Where the app reacts to `scenePhase` (check the file; if there is no `.onChange(of: scenePhase)` in RowCoachApp, add one
  on the RootView chain): on `.active` → `Task { await hrRestorer.run() }`.
- `TrainingSettings.zones` is the existing accessor used in `SessionController.currentZones()`.

## Files
- Read: `HealthHeartRateMerge.swift`, `HealthService.swift` (whole file), `WorkoutStore.swift`,
  `Storage/StoredWorkout.swift`, `Sync/AppSyncStore.swift`, `Sync/SyncShared.swift`, `App/RowCoachApp.swift`.
- Write: `HealthService.swift`, `WorkoutStore.swift`, `RowCoachApp.swift`, new `HealthHeartRateRestorer.swift`.
- Off limits: everything else, especially `Sync/*`, `SyncHealthFilter.swift`, RowCoachKit.

## Acceptance
- `/home/falkue/.local/share/swiftly/bin/swift test --package-path App/RowCoachKit` still green (the app target cannot
  build on Linux; that is expected).
- `grep -n "heartRates(for" App/RowCoach -r` shows the method and its single caller in the restorer.
- For edits use the edit tool (heredocs are blocked). Do not commit. Write `docs/health-match/out/WP-H2-app-summary.md`
  with every changed line range and anything you were unsure about in Swift/HealthKit.
