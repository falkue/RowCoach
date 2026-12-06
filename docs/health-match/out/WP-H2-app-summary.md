# WP-H2-app — Summary

## Ergebnis

Puls aus Apple Health für Fahrten, die ohne Puls über iCloud angekommen sind (z. B. auf dem iPad gerudert),
daher nachgezogen – nur lokal in SwiftData, nie nach iCloud, nie über `AppSyncStore.ride(id:)`. Umsetzung als neues
`HealthHeartRateRestorer` (App-Start, Rückkehr in den Vordergrund, `SyncNotifications.ridesApplied`), dazu ein
`heartRates(for:)` in `HealthService` und ein Matcher-Umstieg von `matchingWorkout` auf `HealthWorkoutMatcher`
(WP-H1). RowCoachKit und `Sync/*` unangetastet.

## Geänderte Dateien

- **Neu:** `App/RowCoach/Health/HealthHeartRateRestorer.swift` (alle Zeilen, 1–82)
  - `@MainActor final class HealthHeartRateRestorer`, `static let maxPerRun = 30`, `giveUpAfterDays = 3` (d),
    `maxAttempts = 3`, `retryInterval = 30 * 60 s`, `attemptsKey = "health.hrRestore.attempts"`.
  - `init`: speichert HealthService/WorkoutStore/UserDefaults (Default `.standard`) und registriert einen
    NotificationCenter-Observer auf `SyncNotifications.ridesApplied` (Queue `.main`, `[weak self]`,
    `Task { @MainActor in await self?.run() }`).
  - `run()` (`@discardableResult`, gibt Anzahl ergänzter Fahrten zurück): `guard !running` + `running` + `defer`;
    `health.refreshStatus()`, `guard health.status == .authorized else return 0`; Attempts aus UserDefaults
    lesen (`[String: [Double]]` = id → `[count, lastAttemptTimeIntervalSince1970]`); Kandidaten =
    `store.items(since: .distantPast)`, `!item.simulated && item.record?.needsHeartRateFromHealth == true`,
    Attempt-Filter (skip bei `now - last < retryInterval`; skip bei `count >= maxAttempts` UND Alter >
    `giveUpAfterDays` Tage), erste `maxPerRun`; je Kandidat `health.heartRates(for: record)` → bei
    `let points` + `mergingHeartRates(points, zones: TrainingSettings.zones)` (nicht nil):
    `store.updateRecord(item, merged)`, id aus Attempts entfernen, Zählung++; sonst `count++` + `last = now`.
    Dict am Ende einmal speichern; Log `restoreLog.info("Puls aus Health nachgetragen: …")` bei `tried > 0`.
- **`App/RowCoach/Health/HealthService.swift`** (702–745)
  - Neue Markierung `// MARK: Puls aus Health für Fahrten anderer Geräte` (702) mit
    `func heartRates(for record: WorkoutRecord) async -> [HeartRatePoint]?` (707–732): `refreshStatus()`,
    Guard `status == .authorized`, Zeitfenster = `[start, end]` (Ende = `start + totalDuration`, falls
    `end <= start`), `workoutsFromThisApp(overlapping:)`, `matchingWorkout` → Guard; Predicat
    Quelle = `HKSource.default()` + `predicateForSamples(start: w.startDate − 10 s, end: w.endDate + 10 s)`;
    `HKSampleQueryDescriptor(.quantitySample(hrType), sortDescriptors: ["startDate"])`;
    `samples.map { HeartRatePoint(date: $0.startDate, bpm: Int($0.quantity.doubleValue(for: bpm).rounded())) }`;
    catch → Log + `nil`. Liest nur, schreibt nichts.
  - `matchingWorkout` (735–740) ersetzt durch Matcher: `workouts.map(Self.candidate)` →
    `HealthWorkoutMatcher.bestMatch(for:in:)` → `workouts.first { $0.uuid.uuidString == best.id }`.
    Kommentar erweitert (Matcher, nicht nur externe ID/Start).
  - Neuer `private static func candidate(_ w: HKWorkout) -> HealthWorkoutCandidate` (742–745) mit
    `externalId` (`HKMetadataKeyExternalUUID`) und `recordId` (`effortRecordKey`).
  - Verhaltensänderung gegenüber WP-H1-konformer Inline-Logik: `matchingWorkout` akzeptiert nun auch Kandidaten,
    die über `recordId` (`RowCoachWorkoutId`) matchen, und fordert bei Start-Nähe 50 % Überlappung der kürzeren
    Dauer (Maximum ± 2 min bleibt). Alle bestehenden Aufrufer (`saveWorkout` 536, `backfillRoute` 691,
    `writeEffort` 860) nutzen das automatisch mit.
- **`App/RowCoach/Storage/WorkoutStore.swift`** (65–77)
  - Doku: „… Belastung und Durchschnittspuls …“
  - `updateRecord`: zusätzlich `item.averageHeartRate = record.summary.averageHeartRate` (Zeile 73).
- **`App/RowCoach/App/RowCoachApp.swift`** (15, 28–29, 82–83, 101)
  - `@State private var hrRestorer: HealthHeartRateRestorer` (15).
  - `init()`: nach `store` — `let hrRestorer = HealthHeartRateRestorer(health: health, store: store)` und
    `_hrRestorer = State(initialValue: hrRestorer)` (28–29).
  - `.task { … }` des WindowGroup: nach `await BodyWeightService.shared.refresh(health: health)` →
    `await hrRestorer.run()` (82–83).
  - Bestehender `.onChange(of: scenePhase)`: in der `.active`-Abarbeitung → `Task { await hrRestorer.run() }` (101).

## Tests / Verifikation

- Acceptance: `swift test --package-path App/RowCoachKit --filter …` → nicht nötig; die Spec verlangt den
  Volllauf. **`swift test --package-path App/RowCoachKit`: 710 Tests, 0 Failures** (172,8 s).
  Keine Änderung im Kit, nur bestätigt.
- Acceptance-Grep: `grep -rn "heartRates(for" App/RowCoach` → Definition in `HealthService.swift:707`, genau ein
  Aufrufer in `HealthHeartRateRestorer.swift:59`. ✓
- App-Target: lauffähig nur auf dem Mac (Swift 6 / iOS 26 / HealthKit) — wie in der Spec erwartet, nicht hier
  kompilierbar.

## Offene Punkte / Hinweise

- **App-Build ungeprüft** (nicht möglich hier): Datei `HealthHeartRateRestorer.swift` wurde nach den bestehenden
  Mustern geschrieben (`ProgramStore`/`ICloudSyncController`), aber nicht kompiliert; `deinit` entfernt den
  Observer bewusst NICHT (kein Deinit-Muster im Codebase; der Observer lebt für die Laufzeit der App).
- `defaults.dictionary(forKey:) as? [String: [Double]]` folgt dem bestehenden Pattern aus `ThresholdStore`
  (`[String: Double]`); die 2-elementige `[count, lastAttemptTimeIntervalSince1970]`-Annahme ist nicht
  validiert — dauerhaft robust gegen Key-Loss: ein fehlender/selektiv beschädigter Eintrag wird als
  `[0, 0]`/`nil` behandelt (Versuch wird wieder aufgenommen).
- Attempts-Format und `Task { await hrRestorer.run() }` bei `.active` und `.task`-Start können kurz hintereinander
  laufen; idempotent (`running`-Guard, Attempts/Retries, Keine doppelten Schreibvorgänge).
- Keine Änderung an Sync-Dateien, `SyncHealthFilter.swift` oder RowCoachKit. Kein `git commit`.
