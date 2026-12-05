# WP-H1: Puls aus Apple Health einer Fahrt wieder zuordnen (Rechenkern, RowCoachKit)

## Goal
Rides sync between devices via iCloud WITHOUT health data (`WorkoutRecord.withoutHealthData()` in
`App/RowCoachKit/Sources/RowCoachKit/Sync/SyncHealthFilter.swift`). Falk rows on the iPad (heart rate goes into Apple
Health), then opens the ride on the iPhone: the ride has no heart rate. Apple Health itself syncs between his devices, so
the heart-rate samples ARE in Health on the iPhone. This package adds the pure logic (no HealthKit) to
1. pick the Health workout that belongs to a ride, and
2. merge heart-rate points into a ride and recompute every heart-rate field.
WP-H2 (later, app side) reads HealthKit and calls this. Only the files named below change.

## Design (follow exactly)
New file `App/RowCoachKit/Sources/RowCoachKit/HealthHeartRateMerge.swift`:

```swift
import Foundation

/// Ein Pulswert aus Apple Health (Zeitpunkt, Schläge pro Minute)
public struct HeartRatePoint: Equatable, Sendable {
    public var date: Date
    public var bpm: Int
    public init(date: Date, bpm: Int)
}

/// Ein Training in Apple Health als Kandidat für eine Fahrt (ohne HealthKit-Typen, damit testbar)
public struct HealthWorkoutCandidate: Equatable, Sendable {
    /// UUID des HKWorkout als Text
    public var id: String
    public var start: Date
    public var end: Date
    /// Metadaten HKMetadataKeyExternalUUID (nachgetragene Trainings tragen die Fahrt-ID)
    public var externalId: String?
    /// Metadaten "RowCoachWorkoutId" (falls vorhanden)
    public var recordId: String?
    public init(id: String, start: Date, end: Date, externalId: String? = nil, recordId: String? = nil)
}

public enum HealthWorkoutMatcher {
    /// Höchste erlaubte Abweichung des Starts (s)
    public static let maxStartOffset: TimeInterval = 120
    /// Das Training in Health, das zu dieser Fahrt gehört:
    /// 1. ein Kandidat mit externalId == record.id.uuidString oder recordId == record.id.uuidString (erster Treffer);
    /// 2. sonst Kandidaten mit |start - record.header.startDate| <= maxStartOffset, deren Zeitraum sich mit dem der
    ///    Fahrt [header.startDate, header.endDate] um mindestens 50 % der kürzeren Dauer überschneidet
    ///    (Dauer 0 → nur die Startbedingung gilt); davon der mit der kleinsten Startabweichung.
    /// Ist header.endDate <= header.startDate, gilt als Ende startDate + summary.totalDuration.
    public static func bestMatch(for record: WorkoutRecord, in candidates: [HealthWorkoutCandidate]) -> HealthWorkoutCandidate?
}

public extension WorkoutRecord {
    /// Fahrt ohne Puls, die aus Apple Health ergänzt werden könnte: kein Sample mit Puls, kein Durchschnittspuls
    /// und keine Demo-Fahrt
    var needsHeartRateFromHealth: Bool

    /// Puls aus Apple Health einsetzen und alle Pulswerte neu berechnen. Jedes Sample bekommt den zeitlich nächsten
    /// Punkt (Zeitpunkt des Samples = header.startDate + sample.time), wenn er höchstens `tolerance` s entfernt ist
    /// und bpm > 0. Liefert nil, wenn danach kein einziges Sample einen Puls hat.
    func mergingHeartRates(_ points: [HeartRatePoint], zones: HeartRateZones?,
                           tolerance: TimeInterval = 5) -> WorkoutRecord?
}
```

`mergingHeartRates` details:
- Points may arrive unsorted: sort by date once, then for each sample find the nearest point by binary search (no
  O(n·m) loop; rides have up to ~10 000 samples and points).
- Existing `sample.heartRate` values that are non-nil stay unchanged (only nil ones are filled).
- Recompute from the merged samples (only samples with heartRate != nil count):
  - `summary.averageHeartRate` = rounded mean of all sample heart rates;
  - `summary.maxHeartRate` = max;
  - `summary.heartRateZoneSeconds` = `zones?.secondsPerZone(samples)` (see `HeartRateZones.swift:94`), nil without zones;
  - each `splits[i].averageHeartRate` = rounded mean over samples with `distance` in (previous split's `endDistance`,
    this split's `endDistance`] (first split: from 0 inclusive), nil if none;
  - each `planPhases[i].averageHeartRate` = rounded mean over samples with `time` in [startTime, endTime), nil if none
    (same rule as `PlanPhaseResult.compute` in PlanEngine.swift ~line 486).
- `header.device.heartRateSource = "health"`. Leave `heartRateUnreliable`, `rrIntervals`, `summary.activeCalories`,
  `heartRateSensorName` untouched.
- Rounding everywhere: `Int((x).rounded())`.

## Files
- Read: `Workout.swift` (WorkoutRecord, WorkoutSample, SplitTime, WorkoutSummary, WorkoutDevice), `HeartRateZones.swift`,
  `Sync/SyncHealthFilter.swift`, `PlanEngine.swift` (PlanPhaseResult), test helper `makeRecord` at the top of
  `Tests/RowCoachKitTests/SyncTests.swift`.
- Write: the new source file above and `App/RowCoachKit/Tests/RowCoachKitTests/HealthHeartRateMergeTests.swift`.
- Off limits: every other file.

## Tests (HealthHeartRateMergeTests.swift; build records like SyncTests.makeRecord, copy a private helper)
1. Matcher: candidate with externalId == record id wins even if its start is 10 min off.
2. Matcher: recordId match wins.
3. Matcher: two candidates at +30 s and −90 s with good overlap → the +30 s one.
4. Matcher: candidate starting 3 min off → nil; candidate at +60 s but only 10 % overlap → nil.
5. needsHeartRateFromHealth: true for `withoutHealthData()` of a ride with HR; false for a ride with HR; false for demo.
6. Merge round trip: ride with HR (1 Hz samples, 30 min, 2 splits, 2 plan phases) → `withoutHealthData()` → points made
   from the original samples (date = start + time, shuffled) → `mergingHeartRates(points, zones: HeartRateZones(maxHR: 190,
   restHR: 50))`: every sample HR equals the original; summary average/max, zone seconds, split and phase averages equal
   the values recomputed from the original samples by the same rules.
7. Tolerance: points 7 s away from every sample → nil; points 3 s away → filled.
8. Partial: points only for the first half → second-half samples stay nil, averages over the first half.
9. No points / all bpm 0 → nil. Existing sample HR is not overwritten.
10. Performance guard: 10 000 samples and 10 000 points merge in < 1 s (XCTest `measure` not needed, simple timing).

## Acceptance
- `/home/falkue/.local/share/swiftly/bin/swift test --package-path App/RowCoachKit --filter HealthHeartRateMergeTests`
  green, then `/home/falkue/.local/share/swiftly/bin/swift test --package-path App/RowCoachKit` green (currently 700).
- For edits use the edit tool (heredocs are blocked). Do not commit. Write `docs/health-match/out/WP-H1-kit-summary.md`.
