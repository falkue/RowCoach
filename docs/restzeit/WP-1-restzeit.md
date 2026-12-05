# WP-1: Ruhige Restzeit im Training („Training noch“)

## Goal
The HUD tile "Training noch" shows `PlanStatus.estimatedRemaining` (App/RowCoachKit/Sources/RowCoachKit/PlanEngine.swift,
computed property `status`). In a distance phase the current phase's share is `remainingDistance / speed`, where `speed`
is `speedEstimate`, an exponential average with only `speedTau = 4` s. The rower's speed varies a little with every stroke,
so with e.g. 2000 m left at 4 m/s (500 s) a 3 % speed wobble moves the clock by ±15 s: it jumps forward and backward.

Afterwards:
1. The remaining time uses a much longer average of the speed, but adapts faster at the start of a phase and near its end
   (so the end of the course is still predicted correctly, also when the rower sprints at the end).
2. The displayed value counts down steadily (about 1 s per second of training clock) and absorbs corrections slowly; it
   never counts upward in normal rowing. Large changes (phase skipped, big real change) are taken over immediately.

Behaviour that must NOT change: phase changes, `remainingTime`, `remainingDistance`, `nextChangeDistance` (gate) of timed
phases (keeps using `speedEstimate`), `overallProgress`, `phaseShares`, `boundaries`, skipping, test parts. All existing
tests in App/RowCoachKit must stay green unchanged.

## Design (follow exactly) – only PlanEngine.swift changes in Sources

### A) Second, slow speed average `etaSpeed`
New stored properties in `PlanEngine`:
```swift
/// Langsame, angepasste Geschwindigkeitsglättung nur für die Restzeit (m/s); nil vor dem ersten Messwert
public private(set) var etaSpeed: Double?
/// Grenzen der Zeitkonstante von `etaSpeed` (s)
public var etaTauMin: Double = 4
public var etaTauMax: Double = 30
/// Trainingsuhr seit Beginn der laufenden Phase, in der `etaSpeed` gelernt hat (s)
private var etaPhaseTime: Double = 0
```
In `update(...)`, directly after the existing `speedEstimate` block, and only if `dt > 0`, the current phase is NOT a rest
phase (`!phases[index].countsWallTime`) and `v > 0.3`:
- `secondsLeft`: if the current phase has `distanceM`, `max(phaseStartDistance + len - distance, 0) / (etaSpeed ?? v)`;
  otherwise `.infinity`.
- `etaPhaseTime += dt`
- `tau = min(max(min(etaPhaseTime / 2, secondsLeft / 4), etaTauMin), etaTauMax)`
- if `etaSpeed == nil` → `etaSpeed = v`, else `etaSpeed = e + (v - e) * (1 - exp(-dt / tau))`.
In `advance(endTime:endDistance:)` set `etaPhaseTime = 0` (keep `etaSpeed` as the seed for the next phase; the short tau
at phase start lets it adapt quickly).

`predictionSpeed` stays for gate/timed phases. Add:
```swift
/// Geschwindigkeit für die Restzeit: langsamer Mittelwert, sonst geglätteter Messwert, sonst Zieltempo der Phase
private func etaPredictionSpeed(_ p: WorkoutPhase) -> Double {
    if let s = etaSpeed { return s }
    return predictionSpeed(p)
}
```
In `status`, for distance phases use `etaPredictionSpeed(p)` for `toChange` (`speed > 0.3 ? r / speed : nil`). Timed
phases keep `changeAt = distance + r * predictionSpeed(p)`.

### B) Steady display (`estimatedRemaining`)
Refactor: move the body of `status` into `private func rawStatus() -> PlanStatus` (unchanged except A). New stored state:
```swift
/// angezeigte Restzeit des Trainings (s), läuft gleichmässig ab und übernimmt Korrekturen langsam
private var shownRemaining: Double?
/// Phase, für die `shownRemaining` gilt
private var shownIndex: Int = -1
/// Korrekturgeschwindigkeit der Anzeige (s pro s Trainingsuhr): weit weg vom Ende / in der letzten Minute
public var etaSlewFar: Double = 0.3
public var etaSlewNear: Double = 1.0
```
At the very end of `update(...)` (after phase changes, before `return status`), call `private mutating func stepShown(dt:)`:
- `let raw = rawStatus()`; if `raw.finished` → `shownRemaining = 0`, `shownIndex = index`, return.
- If `shownRemaining == nil` or `shownIndex != index` → snap: `shownRemaining = raw.estimatedRemaining`, `shownIndex = index`.
- Else: `predicted = max(shownRemaining! - dt, 0)`; `err = raw.estimatedRemaining - predicted`;
  - if `abs(err) > max(15, 0.15 * raw.estimatedRemaining)` → snap to raw;
  - else if `abs(err) <= 1` → `shownRemaining = predicted`;
  - else `rate = raw.estimatedRemaining < 60 ? etaSlewNear : etaSlewFar`;
    `shownRemaining = predicted + (err > 0 ? 1 : -1) * min(abs(err) - 1, rate * dt)`; clamp to `>= 0`.
  (`dt` is the training-clock step already computed in `update`; when it is 0 the display holds.)
`public var status: PlanStatus`: `var s = rawStatus()`; if `!s.finished`, `shownIndex == index` and `shownRemaining != nil`
→ `s.estimatedRemaining = shownRemaining!`; return `s`. (After `skipPhase` etc. `index` differs, so the raw value shows
until the next update snaps.) Note `update` has an early `guard !finished` return – leave it.

Keep `PlanStatus` and its init unchanged. Add doc comments in German like the surrounding code.

## Tests (new file App/RowCoachKit/Tests/RowCoachKitTests/PlanRemainingTimeTests.swift)
Reuse the style of `PlanTests.swift` (struct `Ride` near line 120 shows how to feed `update` in 1 s steps; copy a small
private helper into the new file, do not change PlanTests.swift). Plans built in code with `WorkoutPlan(id:name:phases:)`
and `WorkoutPhase` (see `testSeveralPhasesInOneUpdate`). Feed 1 s steps: activeTime += 1, elapsedTime += 1,
distance += speed, speed passed in.
1. `testSteadyCountdownWithStrokeWobble`: one work phase 2000 m; speed alternates 3.8 / 4.2 m/s every second. After 30 s,
   for every further step until 20 s before the end: `prev - cur` is between 0.6 and 1.4 (never increases).
2. `testAccurateAtConstantSpeed`: 2000 m at 4 m/s; after 20 s, `abs(estimatedRemaining - remainingDistance/4) <= 2`.
3. `testFollowsSustainedSpeedChange`: 3000 m, 4.0 m/s for 200 s then 4.5 m/s; 120 s after the change the estimate is
   within 3 s of `remainingDistance / 4.5`.
4. `testEndSprintIsTracked`: 2000 m, 4.0 m/s until 120 m remain, then 5.0 m/s; at each step with 10…20 m remaining the
   estimate is within 2 s of `remainingDistance / 5`; when finished it is 0.
5. `testSkipSnapsImmediately`: phases work 1000 m, work 1000 m, cooldown 300 s; row 60 s at 4 m/s, `skipPhase()`, one more
   update: `estimatedRemaining` within 3 s of (1000 - distance rowed in phase 2)/speed + 300.
6. `testRestDoesNotPoisonNextDistancePhase`: work 500 m, rest 60 s (wall clock, speed 0, activeTime constant, elapsedTime
   +1), work 500 m. 5 s into the second work phase at 4 m/s the estimate is between 0.8× and 1.25× of the true value
   (`remainingDistance / 4`).
7. `testTimedPhasesUnchanged`: timed plan (warmup 120 s, work 300 s): estimatedRemaining equals the exact remaining time
   (accuracy 1e-6) at several steps with wobbling speed.

## Acceptance
- `cd App/RowCoachKit && /home/falkue/.local/share/swiftly/bin/swift test --filter PlanRemainingTimeTests` green,
  then `cd App/RowCoachKit && /home/falkue/.local/share/swiftly/bin/swift test` green (currently 693 tests).
- Only `PlanEngine.swift` and the new test file change. Do not commit. Write `docs/restzeit/out/WP-1-summary.md`:
  changed files, what was implemented, test counts, open points.
