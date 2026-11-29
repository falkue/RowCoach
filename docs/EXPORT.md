# Datenexport „Alle Daten exportieren“, Stand 29.11.2026

Ziel (Falk, 29.11.2026): Wer seine Daten woanders verwenden will, bekommt eine gut dokumentierte Datei mit **allen**
Werten, die die App speichert, dazu eine Beschreibung, mit der ein anderes Importprogramm oder ein Sprachmodell die
Daten richtig liest. Einstellungen → **Daten** → „Daten exportieren“, in beiden Fassungen, rein lokal ohne Netz.

Abgrenzung: „Server-Daten exportieren“ (docs/SYNC.md, `SyncExport`) zeigt, was auf dem Firebase-Server liegt
(DSGVO-Auskunft). Dieser Export hier ist der lokale Bestand des Geräts und das Austauschformat für andere Programme.

## Bestand: was die App wo speichert

### SwiftData (`StoredWorkout`, App/RowCoach/Storage/StoredWorkout.swift)

Je Fahrt Listenspalten (Start, Strecke, Distanz, Dauer, Tempo, Puls, Health-Status, Simulator, unterbrochen,
Belastung) und das vollständige `WorkoutRecord` (Kit, Workout.swift) als JSON in `payload`:

| Teil | Inhalt | Export |
|---|---|---|
| `header` | Start, Ende, Strecke (id, Titel, Länge), Gerät (Quelle, Typ PM5/FTMS, Namen, Pulsquelle), App-Version, Programm (id, Name), Tempo-Linie, Planeinheit, Rennen (id, Server, Renndistanz), Wetter/Jahreszeit (ohne Funktion) | `workouts[]` Kopf, `course`, `workoutPlan`, `device`, `trainingProgramSession`, `race` (Wetter/Jahreszeit ohne Funktion: nicht exportiert) |
| `summary` | Distanz, Ruderzeit, Gesamtzeit, Tempo, Geschwindigkeit, Schlagzahl, Schläge, Watt Ø/max, Kalorien PM5, aktive Energie, Puls Ø/max, Sekunden je Pulszone, Strecke beendet, Pausen | `summary` |
| `samples` | ca. 1 Hz: Zeit, Distanz, Tempo, Schlagzahl, Watt, Puls | `samples` und `workouts/<datum>_<id>.csv`, `.tcx` |
| `splits` | je 500 m | `splits` |
| `rrIntervals` | RR-Intervalle des Pulsgurts | `rrIntervals_s` (mit Sekundenwerten) |
| `planPhases` | je Programmphase Art, Text, Zeit, Distanz, Schlagzahl, Puls, beendet, übersprungen | `phases` |
| `effort` | Einschätzung der App (1–10, Grundlage), eigene Einschätzung, Zeitpunkt | `effort` |
| `interrupted`, `demo`, `heartRateUnreliable` | Markierungen | `interrupted`, `origin`, `heartRateUnreliable` + `heartRateCheck` |
| Spalte `savedToHealth` | in Apple Health gesichert | nicht exportiert (Zustand der Health-Verbindung) |

Dazu je Fahrt **Kennzahlen** (`metrics`), beim Export gerechnet wie in „Kennzahlen“ (`AdvancedMetrics.compute`, aktive
Schwelle zum Zeitpunkt des Exports, Pulsmodell wie in der App; bei unplausiblem Puls bzw. „Puls-Kennzahlen aus“ ohne
Puls-Kennzahlen, Grund in `unavailable`).

### UserDefaults

Einzige Liste aller Schlüssel mit Entscheidung: `ExportKeys` (Kit, Export/ExportKeys.swift). `tools/check_export_keys.py`
sucht alle Schlüssel im App-Code und meldet neue, die dort fehlen.

| Gruppe | Schlüssel | Export |
|---|---|---|
| Profil | `profile.maxHR`, `profile.restHR`, `profile.best2k`, `profile.weightKg`, `profile.weightAsOf`, `profile.weightFromHealth`, `profile.weightHealthDate` | `profile` |
| Figur | `profile.rower` (Anzeigename, Nationalität, Erscheinung, Boot, Flaggen) | `profile.displayName`, `nationality`, `appearance` |
| Schwelle | `threshold.profile.v1` (Schätzungen, Pulsprofil mit Schwellenpuls und Geburtsjahr, Exponent, Rampenfaktor, Gesundheitsfragen, Vorschläge), `threshold.heartModel`, `threshold.retestDismissed` | `threshold`, `profile.heartRateZones`, `settings.app.thresholdRetestCardsDismissedAt` |
| Trainingsplan | `trainingProgram.active` (Plan, Wochen, Einheiten, Hinweise, Referenz) | `trainingProgram` |
| Training | `training.spokenCues`, `training.countdownSound`, `training.coachStyle`, `training.coachFrequency`, `session.pauseAfter`, `paceLine.enabled`, `paceLine.pace` | `settings.training` |
| Darstellung | `scene.sun`, `hud.targetsInWatts`, `scene.quality`, `traffic.enabled`, `traffic.density`, `courseFilterCountry`, `courseFilterShape` | `settings.display` |
| Kennzahlen, Verlauf | `metrics.heartRateOff`, `history.showSimulated` | `settings.metrics` |
| Motivation | `home.weeklyGoal`, `motivation.goalKind`, `.goalMinutes`, `.goalSince`, `.goalReviewDismissed`, `.successLines`, `.milestones`, `.pauses`, `.intention`, `.reminderLog` | `settings.motivation` |
| Oberfläche | `onboarding.done`, `home.profileBannerDismissed`, `safety.testDoctorHintShown`, `virtualParticipantsInfoSeen` | `settings.app` |
| Geräte | `device.pm5.kind`; `device.pm5`, `device.strap` (Bluetooth-Kennungen) | `settings.devices` (Art; gekoppelt ja/nein statt Kennung) |
| Sync, Einwilligung | `icloud.enabled`, `sync.researchConsent`, `sync.researchConsentAt` | `settings.sync` |
| Rennen | `onlineRaces.mine` | `races.myOnlineRaceIds` |
| **nicht exportiert** | `profile.weightSeen` (Buchhaltung der Gewichtsregel), `sync.node`, `sync.enabled`, `sync.accountActive`, `sync.autoEnableAfterSignIn`, `icloud.lastAccountKey`, `health.estimatedEffort*`, `courseServerURL` (Entwickler), alle Startargumente für Tests (`demo*`, `seedDemoHistory`, `photoMode`, …) | Grund in `ExportKeys.omitted` |

Voreinstellungen: Werte, die nie gespeichert wurden, stehen mit dem Standard der App im Export; `settings.explicitlySet`
nennt die ausdrücklich gesetzten.

### Dateien

| Ort | Inhalt | Export |
|---|---|---|
| Application Support/race-rankings.json | Ranglisten der Turniere (eigene und virtuelle Teilnehmende) | nur eigene Ergebnisse (`races.results`) |
| Application Support/Courses/installed.json + Pakete | geladene Strecken (Dev) | nur die Liste (`courses.available`, mit mitgelieferten) |
| Caches/metrics-digests.json | Kennzahlen-Zwischenspeicher (abgeleitet) | nein; Kennzahlen je Fahrt werden neu gerechnet |
| Application Support/Sync/<uid>.json, .tokens.json | Abgleichsstand Firebase, Change Tokens iCloud | nein (technisch) |
| Application Support/checkpoint | Sicherungspunkt einer laufenden Fahrt | nein (wird beim Start zur normalen Fahrt) |
| Schlüsselbund | Firebase-Anmeldung | nie |

Abgeleitet und mitgegeben: Bestmarken (`bestEfforts`, `PersonalRecords` über die exportierten echten Fahrten),
Pulszonen (`profile.heartRateZones`), Kennzahlen je Fahrt. Nicht gespeichert und nicht exportiert: Meilensteine,
Wochenserie (werden aus den Fahrten gerechnet). Apple Health bleibt in Apple Health.

## Format

ZIP `RowCoach-Export-YYYY-MM-DD.zip` (Datum in Ortszeit):

| Datei | Inhalt |
|---|---|
| `README.md` | Dokumentation für Menschen und Sprachmodelle, mit Zahlen dieses Exports (`ExportReadme`) |
| `rowcoach-export.json` | alles in einer Datei, `format: "rowcoach-export"`, `formatVersion: 1` |
| `rowcoach-export.schema.json` | JSON Schema Draft 2020-12, `description` an jedem Feld (`ExportSchema`) |
| `workouts.csv` | Übersicht, eine Zeile je Fahrt |
| `workouts/<datum>_<id8>.csv` | Sekundenwerte je Fahrt (mit Option Sekundenwerte) |
| `workouts/<datum>_<id8>.tcx` | dieselbe Fahrt als Garmin TCX (Strava, Garmin Connect, TrainingPeaks) |

Regeln (stehen auch in der README des Exports):
- Feldnamen camelCase, **Einheit nach dem Unterstrich**: `distance_m`, `time_s`, `power_w`, `heartRate_bpm`,
  `strokeRate_spm`, `pace_s_per_500m`, `activeEnergy_kcal`. Tabelle `units` im JSON. CSV-Spalten heissen gleich.
- Zeitpunkte ISO 8601 mit Versatz der Zeitzone des Geräts (`2026-11-28T18:05:12+01:00`), `localDate` als Kalendertag.
- Aufzählungen als Text. Fehlendes Feld bzw. leere CSV-Zelle = nicht erfasst. Tempo 0 der Maschine = fehlend.
- JSON mit sortierten Schlüsseln (gleiche Ausgabe auf allen Plattformen); `workouts` am Ende, Messpunkte kompakt, einer
  je Zeile.
- Rundung: Distanz 0,1 m, Zeit 0,01–0,1 s, Tempo 0,01 s, Verhältnisse 3 Stellen.

### Entscheidungen

- **Eigene Transferobjekte im Kit** (`Export/ExportModels.swift`), Eigenschaftsnamen = JSON-Schlüssel. Interne
  Umbenennungen brechen das Format nicht. Neue optionale Felder ohne neue Version; Umbenennen/Entfernen erhöht
  `formatVersion`.
- **README englisch mit deutscher Kurzfassung**, unabhängig von der App-Sprache: Werkzeuge und Sprachmodelle verstehen
  Englisch am besten, Feldnamen und Schema sind ohnehin englisch; die deutsche Kurzfassung erklärt Inhalt und
  Gesundheitsdaten für deutschsprachige Nutzer. Eine Fassung statt zweier hält Schema, README und Beispiele gleich.
- **Kennzahlen mit der aktiven Schwelle beim Export**, wie die App sie heute zeigt (keine Rückrechnung je Datum); im
  JSON und in der README vermerkt, die Schwellen-Historie steht in `threshold.estimates`.
- **Eigener ZIP-Schreiber** (`Export/ZipWriter.swift`, nur Foundation): iOS hat keine ZIP-API. Einträge mit Deflate über
  `NSData.compressed(using: .zlib)` (rohes DEFLATE, iOS/macOS), sonst bzw. wenn es nicht kleiner wird „store“. CRC-32
  selbst. Unter Linux (Tests) nur „store“. Kein ZIP64 (Grenze 4 GiB; Sekundenwerte von 1000 Stunden Rudern sind rund
  0,5 GB unkomprimiert). Gegenüber `NSFileCoordinator(.forUploading)` testbar auf der Spark und ohne Ordner-Präfix.
- **Speicher**: Fahrten werden einzeln geladen (eigener `ModelContext` je Fahrt), ihr JSON-Abschnitt in eine
  Zwischendatei geschrieben; CSV/TCX gehen sofort ins ZIP. Das fertige JSON wird eingeblendet (`.alwaysMapped`) gepackt.
- **TCX**: `Sport="Other"` (TCX kennt kein Rudern; in Strava danach auf „Rudern“ stellen), eine Runde, Trackpoints mit
  Distanz, Puls, Schlagzahl als Kadenz, Watt und Geschwindigkeit (ActivityExtension v2), ohne GPS.
- **Andere Teilnehmende** von Rennen werden nicht exportiert (fremde Daten), nur eigene Ergebnisse.
- **Bluetooth-Kennungen** nicht (nur auf diesem Gerät gültig), nur ob ein Gerät gekoppelt ist.

## Oberfläche

Einstellungen → Daten → Daten exportieren (`DataExportView`, `DataExportModel` in Storage/DataExport.swift):
Erklärung, Optionen (Zeitraum alles / letzte 12 Monate, Sekundenwerte ja, Demo- und Simulatorfahrten nein),
„Alle Daten exportieren“, Fortschritt mit Abbrechen, danach `ShareLink` (Dateien, AirDrop, Mail) und „Neu erstellen“.
Hinweis auf Gesundheitsdaten. Die Datei liegt im temporären Ordner `tmp/Export/` und wird beim nächsten Export ersetzt.

## Code und Tests

| Datei | Inhalt |
|---|---|
| `RowCoachKit/Export/ExportModels.swift` | Transferobjekte, `ExportFormat`, `ExportUnits` |
| `RowCoachKit/Export/ExportBuilder.swift` | Abbildung Fahrt, Profil, Einstellungen, Schwelle, Plan, Rennen, Bestmarken |
| `RowCoachKit/Export/ExportKeys.swift` | UserDefaults-Schlüssel (exportiert/ausgelassen), `ExportStoredValues` |
| `RowCoachKit/Export/ExportFiles.swift` | CSV (Sekundenwerte, Übersicht), TCX |
| `RowCoachKit/Export/ExportReadme.swift`, `ExportSchema.swift` | README-Vorlage mit Zahlen, JSON Schema |
| `RowCoachKit/Export/ExportPackager.swift` | Optionen, Ablauf, ZIP |
| `RowCoachKit/Export/ZipWriter.swift` | ZIP, CRC-32 |
| `RowCoach/Storage/DataExport.swift`, `Views/DataExportView.swift` | App: Daten sammeln, Hintergrund, Oberfläche |
| `tools/check_export.py` | prüft eine Exportdatei (zipfile, jsonschema, CSV, TCX, Vollständigkeit) |
| `tools/check_export_keys.py` | neue UserDefaults-Schlüssel ohne Export-Entscheidung finden |
| `tools/make_export_example.py` | erzeugt `docs/export-beispiel/` aus dem synthetischen Testexport |

Tests: `ExportTests` (CRC, ZIP-Rundlauf, Transferobjekte, Puls unplausibel, Einstellungen mit/ohne Werte, Profil und
Zonen, Rennen nur eigene, CSV, TCX wohlgeformt, Paket-Rundlauf ohne verlorene Messpunkte, Optionen, Schema beschreibt
jedes Feld und alle Pflichtfelder sind da, Python-Prüfung mit `jsonschema`).

Beispiel mit synthetischen Daten: `docs/export-beispiel/` (README, Schema, gekürztes JSON, Übersicht, gekürzte
Sekunden-CSV).

## Später

- FIT-Datei (Garmin) statt bzw. neben TCX; Concept2-Logbuch-Upload (CSV des Logbuchs).
- Import desselben Formats (Gerätewechsel ohne iCloud).
- Kennzahlen mit der Schwelle zum Datum der Fahrt (aus `threshold.estimates`).
