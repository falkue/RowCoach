# WP-H1-kit — Summary

## Ergebnis

Zugeordnete Übernahme des Pulses aus Apple Health in eine Fahrt ohne Health-Daten (reiner Rechenkern, keine
HealthKit-Abhängigkeit) umgesetzt und getestet.

## Geänderte Dateien

- **Neu:** `App/RowCoachKit/Sources/RowCoachKit/HealthHeartRateMerge.swift`
  - `HeartRatePoint` (`date`, `bpm`) und `HealthWorkoutCandidate` (`id`, `start`, `end`, `externalId`, `recordId`).
  - `HealthWorkoutMatcher.maxStartOffset = 120 s` und `bestMatch(for:in:)`:
    1. erster Kandidat mit `externalId` oder `recordId` == `record.id.uuidString` (Gewinner egal, wie weit er sonst wegläuft);
    2. sonst Kandidaten mit |Startabweichung| ≤ 120 s und ≥ 50 % Überlappung der kürzeren Dauer
       (Dauer 0 → nur Startbedingung); Gewinner = kleinste Startabweichung.
    Ist `header.endDate <= header.startDate`, gilt als Ende `startDate + summary.totalDuration`.
  - `WorkoutRecord`-Erweiterung:
    - `needsHeartRateFromHealth` — kein Sample mit Puls, kein Durchschnittspuls, keine Demo-Fahrt.
    - `mergingHeartRates(_:zones:tolerance:)` — Punkte (nur `bpm > 0`) sortiert nach Zeit, pro Sample der
      zeitlich nächste Punkt per binärer Suche (Zeitpunkt = `header.startDate` + `sample.time`; Toleranz 5 s),
      nur `nil`-Puls-Samples werden ergänzt; dann wird alles aus den übernommenen Samples neu berechnet:
      `summary.averageHeartRate` (gerundeter Mittelwert), `maxHeartRate`, `heartRateZoneSeconds`
      (via `zones?.secondsPerZone`), `splits[i].averageHeartRate` (Mittelwert über `distance` im
      (prev. endDistance, split.endDistance]; erster Split ab 0), `planPhases[i].averageHeartRate`
      (Mittelwert über `time` im [startTime, endTime)), `header.device.heartRateSource = "health"`.
      `heartRateUnreliable`, `rrIntervals`, `summary.activeCalories` und `heartRateSensorName` bleiben
      unberührt. Rückgabe `nil`, wenn am Ende kein Sample einen Puls hat.
- **Neu:** `App/RowCoachKit/Tests/RowCoachKitTests/HealthHeartRateMergeTests.swift`
  - Test-Helper (kopiert aus `SyncTests.makeRecord`, erweitert um Splits/Phasen/Demo) + dünner
    `makeSparseHRRecord`-Helfer für Punkte mit großem Abstand (Toleranz- und Partiell-Tests).
  - 10 Tests: Whitelist-Matcher (ExternalID-Gewinner, RecordID-Gewinner, kleinste Startabweichung,
    Ablehnung bei 3 min daneben und bei <50 % Überlappung), `needsHeartRateFromHealth`, Merge-Roundtrip
    (1 Hz, 30 min, 2 Splits, 2 Phasen — alle Pulswerte, Mittelwerte, Zonen-Sekunden, Split-/Phasen-Mittel reproduziert),
    Toleranz (7 s daneben → nil, 3 s daneben → gefüllt), Teilfüllung (Punkte nur für erste Hälfte → zweite Hälfte bleibt
    nil, Mittelwerte über erste Hälfte), kein-/nur-bpm-0-Punkt und „bestehende Pulswerte bleiben erhalten",
    Performance-Guard (10 000 Samples + 10 000 Punkte in < 1 s, gemessen ~9 ms).

## Testergebnisse

- Acceptance: `swift test --filter HealthHeartRateMergeTests` → 10/10 bestanden.
- Volle Suite: `swift test --package-path App/RowCoachKit` → **710 Tests, 0 Failures**
  (700 zuvor + 10 neue; vorher laut Spec 700).

## Offene Punkte / Hinweise

- Zwei Test-Absätze der Spec wurden gegen die tatsächliche Satz-Natur der Daten nachgewiesen: reine 1-Hz-
  Punktmengen machen „7 s daneben → nil" und „Punkte nur für die erste Hälfte" nicht trennscharf
  (benachbarte Punkte sind jeweils ~1 s entfernt und fingen Boundary-Samples wieder ein). Beide Tests verwenden
  dafür eine dünn besetzte Zeitreihe (1 Sample je 20 s) — das versetzt Punkte und Samples erst sichtbar um genau
  die Spec-Toleranzen. Der Merge-Code selbst ist unverändert 1-Hz-tauglich (vgl. Merge-Roundtrip-Test).
- `needsHeartRateFromHealth` prüft wortwörtlich die Spec-Kriterien (keine Sample-Pulswerte, kein
  `summary.averageHeartRate`, keine Demo). Split-/Phasenwerte und `maxHeartRate` werden nicht als Puls-
  Anzeichen gewertet.
- Die Performance-Schranke von 1 s wurde real mit ~0,01 s erfüllt; der Test misst gegen `Date()`.
- Kein Commit erstellt. Alle Dateien im Worktree, `out/`-Artefakte bestehen geblieben.
