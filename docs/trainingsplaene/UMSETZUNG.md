# Trainingspläne in der App: Umsetzung

Stand 26.11.2026, ergänzt 29.11.2026 (Abschnitt 9). Setzt die Regeln aus `RECHERCHE.md`, Kapitel 5, um. Alles läuft lokal und offline: kein Konto,
kein Netz. Die Logik liegt in RowCoachKit (nur Foundation, läuft auch unter Linux und Android), die iOS-App zeigt sie an
und speichert den Zustand.

## 1. Dateien

| Datei | Inhalt |
|---|---|
| `App/RowCoach/Resources/training_plans.json` | 18 Pläne (seit 29.11.2026 mit `grundlage-puls-8-wochen`; erzeugt mit `docs/trainingsplaene/gen_training_plans.py`, das auch `PLAENE.md` schreibt) |
| `App/RowCoach/Resources/plans.json` | 176 Programme (seit 29.11.2026 mit den 45 `puls-*` und 15 `watt-*` aus `docs/plans-new/puls.json` und `schwellenprozent.json`; 26.11. neu: `einsteiger-5x1-2x5`, `grundlage-locker-45`, `grundlage-6000m-ut2`, `grundlage-12000m-ut2`, `langdistanz-ut2-120`, `langdistanz-ut2-150`, `langdistanz-hmp-50`; Quelle `docs/plans-new/grundlage.json`, Generator `docs/plans-new/generators/gen_grundlage_ergaenzung.py`, dann `App/l10n/merge_plans.py`) |
| `RowCoachKit/…/TrainingProgram.swift` | Modell und tolerantes Lesen: `TrainingProgram`, `ProgramWeek`, `ProgramSession`, `ProgramRules`, `MissedSessionPolicy`, `TrainingProgramCatalog`, `ProgramFilter`, `TrainingProgramCategory`, `ProgramWeekClass` |
| `RowCoachKit/…/TrainingProgramScheduler.swift` | Verteilung auf Wunschtage (`placeWeek`), Regelprüfung (`valid`), `Weekday`, `ProgramDays`, Vorschlag der Wunschtage, `ProgramStartProblem` |
| `RowCoachKit/…/ActiveTrainingProgram.swift` | Zustand (`ActiveTrainingProgram`, `ScheduledProgramSession`, `ProgramWeekRun`, `ProgramNotice`, `ReferenceProposal`, `ProgramSessionRef`) und Logik (`TrainingProgramEngine`): Start, Abgleich, Verpasstes, Pause/Wiedereinstieg, RPE- und Test-Regeln, Tagesplan (`ProgramAgenda`) |
| `RowCoachKit/…/DailySuggestion.swift` | Regel „plan“ und „planRest“, `ProgramContext` |
| `RowCoachKit/…/Workout.swift`, `TrainingStats.swift` | `WorkoutHeader.trainingProgram` und `TrainingSession.programRef`: Bezug der Fahrt auf die Einheit |
| `RowCoachKit/Tests/…/TrainingProgramTests.swift` | 45 Tests (Katalog, Verteilung, Engine, Tagesvorschlag) |
| `App/RowCoach/Storage/ProgramStore.swift` | `ProgramLibrary` (Katalog aus dem Bundle) und `ProgramStore` (Zustand als JSON in UserDefaults `trainingProgram.active`) |
| `App/RowCoach/Views/ProgramViews.swift` | Tab „Pläne“: Liste, Detail, „Plan starten“, aktiver Plan |
| `App/RowCoach/Views/RootView.swift` | Tab „Pläne“, `ProgramsTab`, Start einer Fahrt mit Bezug |
| `App/RowCoach/Views/Home/HomeModel.swift`, `SuggestionCard.swift` | Abgleich bei jedem Neurechnen, „Heute laut Plan“ / „Ruhetag laut Plan“ |
| `App/RowCoach/Session/SessionController.swift`, `Views/RowingView.swift` | Bezug und Tempo-Anpassung beim Start, Bezug im gespeicherten Training |

## 2. Ablauf

1. **Start** (`TrainingProgramEngine.start`): Wunschtage prüfen (weniger als `sessionsPerWeek.min` → `tooFewDays`,
   Hinweis auf „Form halten“), erste Planwoche ab Startdatum anlegen und verteilen.
2. **Abgleich** (`update`, bei jedem Neurechnen des Startbildschirms über `ProgramStore.sync`):
   Fahrten zuordnen → 10 Tage ohne Fahrt: pausieren → verpasste Tage behandeln → Wochenwechsel (auch mehrere) →
   RPE-Regeln → Tests auswerten.
3. **Tagesvorschlag**: `agenda` liefert die Tage der laufenden Woche und eine Vorschau der nächsten; `DailySuggestion`
   wählt daraus.
4. **Fahrt aus dem Plan**: `ProgramStore.launchRef` (vorgemerkte Einheit aus der Wochenansicht, sonst die heutige bzw.
   nächste offene Einheit mit diesem Programm) → `RideLaunch.programRef` → `SessionController.prepare` →
   `WorkoutHeader.trainingProgram`. Fahrten ohne Bezug zählen trotzdem, wenn ihr Programm in derselben Planwoche offen
   ist (gleicher Tag zuerst).

Eine Planwoche (`ProgramWeekRun`) dauert 7 Tage ab ihrem Start (nicht Mo–So); sie kann um höchstens 2 Tage länger
werden (Policy `shift`) oder für die Zieleinheit weiter. Wiederholte Wochen und der Wiedereinstieg sind eigene
Planwochen mit fortlaufender Nummer `run`.

## 3. Regeln und wo sie stehen

| Regel (RECHERCHE) | Umsetzung |
|---|---|
| 5.1 Pflicht-Einheiten in Slot-Reihenfolge auf die frühesten Wunschtage | `TrainingProgramScheduler.placeWeek` / `assign`: Teilmengen der Tage lexikografisch, je Teilmenge die Anordnung mit den wenigsten Vertauschungen |
| 5.1 hart nie an Folgetagen, ≥ 48 h, Masters 72 h, auch über die Wochengrenze | `ProgramRules.hardGapDays` (Stunden / 24, aufgerundet), `valid`; die Tage der Vorwoche gehen als `fixed` ein |
| 5.1 höchstens `maxConsecutiveDays` hintereinander (Einsteiger: Ruhetag) | `valid` |
| 5.1 sonst tauschen → späterer Wunschtag → leichte Variante | Reihenfolge in `placeWeek`; zuletzt wird „Tage hintereinander“ gelockert |
| 5.1 freiwillige auf übrige Tage, sonst entfallen | `placeWeek`, Rest bleibt „ohne Tag“ und wird an Ruhetagen angeboten |
| 5.2 Verpasstes zuerst in der Woche verschieben | `handleMissed` → `freeDay` (nur Wunschtage, ausser `allowAnyDay`) |
| 5.2 `shift` / `replace-easy` / `skip` | `handleMissed`; `shift` nutzt auch andere Tage und verlängert die Woche um höchstens 2 Tage |
| 5.2 nie zwei harte nachholen | `ProgramWeekRun.rescheduledHard` (nur eine harte Einheit je Woche wird verschoben) |
| 5.2 nie zwei Einheiten an einem Tag | `occupied`/`freeDay`, Tage mit erledigter Einheit fallen beim Verteilen weg |
| 5.2 Zieleinheit verschieben, nie streichen | `handleMissed` (`event`): erster passender Tag ab heute, notfalls bis 14 Tage nach Wochenende, Woche wird verlängert |
| 5.2 Einsteiger: Woche wiederholen ab `repeatWeekIfMissed` | `startNextRun` (zählt entfallene Pflicht-Einheiten, nicht „pausiert“) |
| 5.3 pausieren (Nutzer oder 10 Tage ohne Fahrt) | `pause`; `update` setzt `autoPaused` mit Pausenbeginn am Tag nach der letzten Fahrt |
| 5.3 bis 7 Tage: weiter, erste harte leicht | `resume`: dieselbe Woche ab heute, erledigte Einheiten der Woche entfallen (`alreadyDone`), `easyFirstHard` |
| 5.3 8–14 Tage: letzte vollständige Woche, −1 bis −2 s | Woche davor; `paceAdjustment` +1 (bis 10 Tage) bzw. +2 |
| 5.3 15–28 Tage: Wiedereinstieg ab Woche 2 (ab 21 Tagen ab Woche 1), dann eine Woche vor dem Stand | `ProgramBridge`, `paceAdjustment` + Pausenwochen |
| 5.3 29–56 Tage: ganzer Wiedereinstieg, dann Blockbeginn, Retest | `blockStart` (Woche nach der letzten leichteren Woche), Hinweis `retestSuggested` |
| 5.3 über 8 Wochen: neu starten, Retest | Woche 1, Hinweise `restarted` und `retestSuggested` |
| 5.4 Test → Referenz (Paul's Law), schlechter nur nach Rückfrage | `evaluateTests`, `estimateBest2k` (Tempo der Belastungsphasen, +5 s/500 m je Verdopplung); schneller → `ProgramStore` übernimmt sofort, langsamer → Rückfrage in der Wochenansicht; ein Test setzt `paceAdjustment` zurück |
| 5.5 RPE: 3 leichte ≥ 7 (2 ≥ 9) → nächste Woche leichter | `applyEffortRules` → `forceDeloadNext`; die Woche ersetzt harte Einheiten durch die leichte Variante, freiwillige entfallen |
| 5.5 2 harte RPE 10 und Tempo > 2 s verfehlt → −1 bis −2 s | `paceAdjustment` +2, Hinweis `paceLowered` |
| 5.5 3 harte RPE ≤ 6 und Ziel erreicht → Retest | Hinweis `retestSuggested` |
| 5.5 nach leichterer Woche weiter hoher RPE → Pause vorschlagen | Hinweis `pauseSuggested` |
| 5.6 Tagesvorschlag | siehe Abschnitt 4 |

Tempo-Anpassung: `paceAdjustment` (s/500 m, positiv = langsamer) wirkt nur bei Fahrten aus dem Plan: Die App rechnet
die Ziele mit `best2k + 4 × paceAdjustment` (`SessionController.prepare`, HUD in `RowingView`). Die gespeicherte
Bestzeit bleibt unverändert.

Erledigt zählt eine Fahrt, wenn sie zu Ende gefahren wurde oder mindestens 60 % der geplanten Ruderzeit erreicht.

## 4. Tagesvorschlag mit Plan (`DailySuggestion.make(…, program:)`)

- Regel 0 nur, wenn der Plan schon über 7 Tage läuft und die letzte Fahrt über 7 Tage her ist (der Plan führt
  Einsteiger selbst; „weniger als 3 Fahrten“ gilt mit Plan nicht).
- Regel 1 gewinnt gegen eine harte oder mittlere Planeinheit (Begründung: „… heute locker; X rückt auf einen späteren
  Tag“). Die Einheit bleibt geplant und wird am Abend als verpasst behandelt, also nach 5.2 verschoben.
- Regel „plan“: Einheit des Tages, Begründung „Woche 5 von 12 · Einheit 2 von 3“ (bzw. „freiwillige Einheit“, „Ziel des
  Plans“, „Wiedereinstieg: …“).
- Regel „planRest“: kein Plantag → freiwillige Einheit der Woche ohne Tag, sonst Regeneration 20; Alternativen wie
  bisher (lockere Grundlage, „Frei rudern“).
- Regeln 2, 3 und 5 ruhen; Regel 4 ersetzt eine harte Planeinheit nur, wenn der Plan keinen eigenen Test hat.
- Heute schon gerudert: Vorschlag für morgen aus dem Plan (auch aus der Vorschau der nächsten Woche).
- Pausierter Plan: die gewohnten Regeln 0–5.

## 5. Schnittstellen

```swift
// Kit
TrainingProgramCatalog.loadBundled() / .decode(Data) / .program(id:) / .missingPlanIds(in:)
TrainingProgramScheduler.suggestedWeekdays(count:maxConsecutiveDays:), .check(weekdays:program:)
TrainingProgramEngine.start(program:startDate:weekdays:env:now:) throws -> ActiveTrainingProgram   // Fehler: ProgramStartProblem
TrainingProgramEngine.update(&state, rides:now:env:)
TrainingProgramEngine.pause(&state, now:calendar:) / .resume(&state, now:env:)
TrainingProgramEngine.swapToEasy(&state, sessionId:env:) / .restoreOriginal / .dismissNotice / .resolveReference
TrainingProgramEngine.agenda(state, now:env:) -> ProgramAgenda?   // für DailySuggestion
TrainingProgramEngine.preview(state, now:env:)                    // nächste Woche
TrainingProgramEngine.progress(state, env:) -> (week, weeks, doneShare)
TrainingProgramEngine.launchRef(state, planId:now:calendar:) -> ProgramSessionRef?
ProgramRide(session: TrainingSession)                             // Fahrt aus Sicht des Plans
DailySuggestion.make(…, program: ProgramAgenda?)                  // neue Regeln .plan / .planRest, .program-Kontext
// App
ProgramStore: start, pause, resume, end, swapToEasy, restoreOriginal, dismissNotice, answerReference, sync,
              agenda, preview, prepareLaunch, launchRef, paceAdjustment
```

`ProgramEnvironment` bündelt Katalog, Programme (plans.json), Kalender (`TrainingCalendar.swiss()`) und
2000-m-Referenz. Alle Funktionen sind deterministisch.

## 6. Oberfläche (Tab „Pläne“)

- **Liste**: oben der aktive Plan (Name, Woche x von n, Fortschritt, „Heute: …“), darunter Filter (Niveau als
  Segmente, Ziel/Kategorie als Chips, Länge als Menü, Suche) und Kacheln mit Wochen, Einheiten pro Woche,
  Kurzbeschreibung und Wochenbalken (Höhe = Minuten, hell = leichter/Tapering, orange = Zieleinheit).
- **Detail**: Ziel, Voraussetzungen, Wochenbalken, „So läuft der Plan“ (Regeln in Klartext), alle Wochen mit Fokus,
  Kennzeichen und Einheiten (Farbe nach Härte, Länge, Phasenbalken wie bei Programmen; antippen öffnet das Programm),
  Belege und Quellen. Unten „Plan starten“ bzw. „Zum aktiven Plan“.
- **Plan starten** (Sheet): sieben Tasten Mo–So mit Vorschlag nach Einheiten pro Woche, Startdatum (heute bis +60 Tage),
  Vorschau der ersten Woche, Hinweis, wenn ein laufender Plan ersetzt wird.
- **Aktiver Plan**: „Woche x von n“, Fokus, Kennzeichen (leichter, Tapering, Wiederholung, Tempo +s), Fortschritt,
  Wochenbalken mit der laufenden Woche; Hinweise (schliessbar) und Rückfrage zur Referenz; „Diese Woche“ Tag für Tag
  (Einheit oder Ruhetag, Status erledigt / offen / verschoben / entfallen, „Starten“, „Leichter“ bzw. „Wie geplant“);
  freiwillige Einheiten ohne Tag; „Nächste Woche“; „Plan pausieren“/„Fortsetzen“ und „Plan beenden“ (mit Rückfrage).
- **Startseite**: Kicker „Heute laut Plan“, „Ruhetag laut Plan“ oder „Heute: Ziel deines Plans“; Begründung mit Woche
  und Einheit.
- Wortwahl: verpasste Einheiten heissen in der App „entfallen“, nie „verpasst“ (docs/motivation/RECHERCHE.md, #4: keine
  Schuld-Sprache). Ruhetage werden als Teil des Plans gezeigt.

## 7. Tests und Prüfungen

- `cd App/RowCoachKit && swift test -j 4` (Linux und macOS); `tools/kit_check.sh` (Linux + Android-Bau).
- `TrainingProgramTests.swift`: Katalog (alle 18 Pläne, jede planId existiert, tolerantes Lesen, Filter, alle Pläne
  laufen mit perfekter Einhaltung bis zum Ende ohne Regelverstoss), Verteilung (Reihenfolge, harte Einheiten, Ruhetag
  Einsteiger, Masters 72 h über die Wochengrenze, Ersatz durch leichte Variante, zu wenige Tage, freiwillige),
  Engine (Erledigt per Bezug und per Programm, Wochenwechsel mit Abstand über die Grenze, Verschieben, nie zwei harte
  nachholen, `skip`, `shift` mit Verlängerung, Woche wiederholen, Zieleinheit, offene Pläne, Pausen 4/3/10/18/40/76
  Tage, automatische Pause, RPE-Regeln, Tests und Referenz, Paul's Law, Tausch, Codable), Tagesvorschlag (Plantag,
  Ruhetag, Regel 1 vor harter Planeinheit, Regeln 2–5 ruhen, morgen aus Plan, Vorschau, Pause).
- Daten: `python3 App/l10n/check_training_plans.py` (18 Pläne, 0 Fehler, 0 Warnungen),
  `python3 App/l10n/merge_plans.py --check`, `python3 App/l10n/build_catalog.py --check` (0 ohne Englisch).

## 8. Offen

- Erinnerung zur gewählten Zeit (Wenn-dann-Plan, docs/motivation/RECHERCHE.md #3) ist nicht Teil dieser Umsetzung;
  die Wunschtage liegen im Zustand bereit (`ActiveTrainingProgram.weekdays`).
- Wunschtage nachträglich ändern: heute nur über „Plan beenden“ und neu starten.
- Das 80/20-Ziel (Regel 3) erscheint mit Plan nicht als eigener Hinweis; die Pläne liegen rechnerisch bei 75–85 %
  Zeit in Zone 1–2, die Wochenkarte „Leicht und hart“ zeigt den Anteil weiter.
- Saison (`season: winter`) wird im Detail genannt, aber nicht nach Halbkugel empfohlen.

## 9. Puls- und Watt-Varianten in den Plänen (29.11.2026)

Die 45 puls-geführten (`puls-*`, Phasen mit `hrLead`) und 15 watt-geführten Programme (`watt-*`, `powerPctMin/Max` in %
der Schwelle) wurden vorher sportmedizinisch geprüft (`docs/plans-new/puls.md` und `schwellenprozent.md`, je Abschnitt
„Sportmedizinische Prüfung (29.11.2026)“) und danach in die Pläne eingebaut.

**Umsetzung im Generator**: Tabelle `SWAPS` und Funktion `apply_swaps` in `gen_training_plans.py`. Die Wochenlisten der
Pläne bleiben im Original lesbar; der Tausch wird beim Erzeugen angewendet und prüft selbst:
- gleiche Intensität (Tag easy/moderate/hard), Dauer höchstens 15 min anders, in leichteren Wochen nicht länger;
- keine Tausche in Taper-Wochen und nie an Zieleinheiten (Tests, Rennen) – Woche, Zahl der Einheiten, Reihenfolge
  hart/leicht, Deload, Tapering und Tests bleiben also gleich;
- jede getauschte Einheit bekommt eine Notiz: Puls („Puls führt (Pulsgurt nötig) … Ohne Pulsgurt oder mit
  pulssenkenden Medikamenten im Gesprächstempo rudern.“) bzw. Watt („Ziel in % deiner Schwelle … ohne Test rechnet die
  App sie aus der 2k-Bestzeit.“). Entkopplungstests (`puls-entkopplung-*`) stehen zweimal im Plan, mit Vergleichsnotiz.

**Wo und warum**
- Puls ersetzt vor allem lockere Grundlage- und Langdistanz-Einheiten (UT2), dazu einzelne UT1-Einheiten
  (`grundlage-ut1-3x15` → `puls-ut1-2x20`, `langdistanz-60min` → `puls-progressiv-70`). Begründung: Bei langer
  gleichmässiger Belastung erreicht der Puls ein Plateau; Puls-Führung hält „locker“ auch bei Müdigkeit, Hitze und
  Cardiac Drift locker (Concept2 2025; Achten & Jeukendrup 2003; Seiler & Kjerland 2006: Verteilung nach Puls oder RPE
  ähnlich). Besonders in den Plänen Masters, Wiedereinstieg, Polarisiert, Grundlage Winter, Halbmarathon, Marathon,
  Einstieg 8 Wochen und Fitness: dort 33–40 % der lockeren Einheiten ohne Technik-Einheiten (Masters 6 von 16,
  Polarisiert 10 von 26, Halbmarathon 11 von 30, Marathon 15 von 42, Grundlage Winter 7 von 22, Fitness 5 von 14,
  Einstieg 8 Wochen 5 von 15, Wiedereinstieg 2 von 5). In den 2k-Plänen und im Pete-artigen Plan 11–31 %, in Erhaltung
  20 %; Einstieg 4 Wochen (Technik lernen, oft noch kein Pulsgurt) und Wettkampf-Tapering bleiben unverändert.
- Einsteiger-Pläne bekommen nur `puls-einstieg-*` (Zone 1–2); in leichteren Wochen nur Tausch gleicher Dauer
  (z. B. `regeneration-20` → `puls-einstieg-regeneration-20`).
- Watt ersetzt Schwellen-Einheiten nach Tempo in den Plänen für Fortgeschrittene und Leistung (2k 8/12 Wochen,
  5000 m, Pete-artig) mit ähnlicher Belastungszeit: `schwelle-4x6`/`schwelle-3x2000` → `watt-over-under-3x2000m`
  (je ca. 24 min Belastung), `schwelle-3x10`/`schwelle-2x15`/`schwelle-4x2000` → `watt-schwelle-3x12-95-100`
  (36 statt 30–32 min Belastung, deshalb höchstens zweimal je Plan), `schwelle-5x1500` → `watt-schwelle-treppe-90-105`
  (Leistung). Mittlere Einheiten: `langdistanz-60min` → `watt-60min-sweetspot-einschuebe` (2k Leistung, Marathon),
  `schwelle-30-progressiv` → `watt-sweetspot-3x8` (Masters Woche 8: klares Wattziel statt Tempo, rund 24 min bei
  88–92 % der Schwelle, ein harter Reiz pro Woche bleibt). Pro Plan bleiben die meisten Schwellen-Einheiten nach Tempo.
- Hitze-Programme (`puls-hitze-*`) sind in keinem Plan fest eingebaut, weil die Pläne keine Jahreszeit kennen
  (offen: Tagesvorschlag bei Hitze, siehe unten).

**Neuer Plan `grundlage-puls-8-wochen`** („Grundlage nach Puls in 8 Wochen“, Einsteiger, 3 + 1 Einheiten, Deload
Woche 4 und 8): Zone 2 nach Puls lernen und bei gleichem Puls schneller werden; Woche 1 und 8 mit demselben
Zone-2-Vergleich (`puls-einstieg-z2-referenz-30`, in Woche 8 als Zieleinheit). Rund 60 % der Einheiten puls-geführt,
dazu pro Woche eine kurze zügige oder harte Einheit nach Tempo und Technik. Unterschied zum Bestand: kein anderer Plan
ist puls-geführt und misst die Grundlage über denselben Zone-2-Test; Zielgruppe Masters, Wiedereinstieg, warme Tage
(Voraussetzung: Pulsgurt; mit Betablockern einen Plan nach Tempo wählen). Belege: Concept2 2025 (Pulszonen),
Wolfson 2019, Seiler & Tønnessen 2009, Seiler & Kjerland 2006, ACSM 2011, ACSM-Screening 2015 (Riebe et al.),
Achten & Jeukendrup 2003. Swift-Test `testBundledCatalogLoadsAll18PlansAndEveryPlanIdExists` zählt jetzt 18 Pläne.

**Alle Tausche**

| Plan | Woche | ersetzt → neu |
|---|---|---|
| `einstieg-8-wochen-5000m` | 4 | `regeneration-20` → `puls-einstieg-z2-20` |
| `einstieg-8-wochen-5000m` | 5 | `grundlage-3x10-r20` → `puls-einstieg-z2-40` |
| `einstieg-8-wochen-5000m` | 6 | `grundlage-locker-30` → `puls-einstieg-progressiv-z1-z2` |
| `einstieg-8-wochen-5000m` | 7 | `grundlage-3x10-r20` → `puls-einstieg-deckel-5x5`; `grundlage-rate-cap-r18` → `puls-einstieg-z2-40` |
| `fitness-3x-12-wochen` | 5 | `grundlage-rate-cap-r18` → `puls-einstieg-z2-40` |
| `fitness-3x-12-wochen` | 6 | `grundlage-3x10-r20` → `puls-einstieg-deckel-5x5` |
| `fitness-3x-12-wochen` | 8 | `regeneration-20` → `puls-einstieg-regeneration-20` |
| `fitness-3x-12-wochen` | 10 | `grundlage-3x10-r20` → `puls-einstieg-drift-check-40` |
| `fitness-3x-12-wochen` | 11 | `grundlage-locker-45` → `puls-einstieg-z2-50` |
| `erhaltung-2x` | 2 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `erhaltung-2x` | 6 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `wiedereinstieg-3-wochen` | 1 | `grundlage-3x10-r20` → `puls-einstieg-z2-40` |
| `wiedereinstieg-3-wochen` | 2 | `grundlage-5000m-ut2` → `puls-einstieg-z2-referenz-30` |
| `grundlage-winter-12-wochen` | 2 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `grundlage-winter-12-wochen` | 3 | `grundlage-2x30-r18` → `puls-z2-60-2x22` |
| `grundlage-winter-12-wochen` | 5 | `grundlage-ut1-3x15` → `puls-ut1-2x20`; `grundlage-3x20-r20` → `puls-entkopplung-2x25` |
| `grundlage-winter-12-wochen` | 6 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `grundlage-winter-12-wochen` | 7 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `grundlage-winter-12-wochen` | 9 | `grundlage-2x30-r18` → `puls-z2-60-2x22` |
| `grundlage-winter-12-wochen` | 10 | `grundlage-progressiv-4x10` → `puls-treppe-2-3-2-45` |
| `grundlage-winter-12-wochen` | 11 | `grundlage-3x20-r20` → `puls-entkopplung-2x25` |
| `test-2000m-8-wochen-einsteiger` | 3 | `grundlage-3x10-r20` → `puls-einstieg-z2-40` |
| `test-2000m-8-wochen-einsteiger` | 6 | `grundlage-3x10-r20` → `puls-einstieg-deckel-5x5` |
| `test-2000m-8-wochen-fortgeschritten` | 2 | `schwelle-4x6` → `watt-over-under-3x2000m`; `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `test-2000m-8-wochen-fortgeschritten` | 3 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `test-2000m-8-wochen-fortgeschritten` | 5 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `test-2000m-8-wochen-fortgeschritten` | 6 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `test-2000m-12-wochen-fortgeschritten` | 2 | `schwelle-3x10` → `watt-schwelle-3x12-95-100`; `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `test-2000m-12-wochen-fortgeschritten` | 5 | `grundlage-3x20-r20` → `puls-entkopplung-2x25` |
| `test-2000m-12-wochen-fortgeschritten` | 7 | `schwelle-3x2000` → `watt-over-under-3x2000m`; `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `test-2000m-12-wochen-fortgeschritten` | 9 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `test-2000m-12-wochen-leistung` | 1 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `test-2000m-12-wochen-leistung` | 2 | `schwelle-4x2000` → `watt-schwelle-3x12-95-100` |
| `test-2000m-12-wochen-leistung` | 3 | `langdistanz-60min` → `watt-60min-sweetspot-einschuebe` |
| `test-2000m-12-wochen-leistung` | 5 | `schwelle-5x1500` → `watt-schwelle-treppe-90-105`; `grundlage-2x30-r18` → `puls-entkopplung-2x30` |
| `test-2000m-12-wochen-leistung` | 7 | `langdistanz-60min` → `puls-progressiv-70` |
| `test-2000m-12-wochen-leistung` | 9 | `grundlage-2x30-r18` → `puls-entkopplung-2x30` |
| `test-2000m-12-wochen-leistung` | 10 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `langdistanz-5000m-8-wochen` | 2 | `schwelle-3x2000` → `watt-over-under-3x2000m`; `grundlage-3x10-r20` → `puls-einstieg-z2-40` |
| `langdistanz-5000m-8-wochen` | 3 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `langdistanz-5000m-8-wochen` | 5 | `schwelle-2x15` → `watt-schwelle-3x12-95-100` |
| `langdistanz-5000m-8-wochen` | 6 | `grundlage-10000m-ut2` → `puls-z2-60-2x22` |
| `langdistanz-5000m-8-wochen` | 7 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `halbmarathon-12-wochen` | 1 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `halbmarathon-12-wochen` | 2 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50`; `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `halbmarathon-12-wochen` | 3 | `grundlage-3x20-r20` → `puls-z2-75-4x15`; `grundlage-ut1-3x15` → `puls-ut1-2x20` |
| `halbmarathon-12-wochen` | 5 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `halbmarathon-12-wochen` | 6 | `grundlage-3x20-r20` → `puls-entkopplung-2x25` |
| `halbmarathon-12-wochen` | 7 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `halbmarathon-12-wochen` | 9 | `langdistanz-ut2-90` → `puls-z2-90-3x24`; `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `halbmarathon-12-wochen` | 10 | `grundlage-2x30-r18` → `puls-z2-60-2x22` |
| `halbmarathon-12-wochen` | 11 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `marathon-16-wochen` | 1 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40`; `grundlage-ut1-3x15` → `puls-ut1-2x20` |
| `marathon-16-wochen` | 2 | `grundlage-3x20-r20` → `puls-z2-75-4x15`; `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `marathon-16-wochen` | 3 | `grundlage-2x30-r18` → `puls-entkopplung-2x30` |
| `marathon-16-wochen` | 5 | `langdistanz-60min` → `watt-60min-sweetspot-einschuebe`; `grundlage-3x20-r20` → `puls-z2-75-4x15`; `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `marathon-16-wochen` | 6 | `langdistanz-ut2-90` → `puls-z2-90-76-am-stueck` |
| `marathon-16-wochen` | 7 | `grundlage-3x20-r20` → `puls-langdistanz-rate-cap-r20`; `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `marathon-16-wochen` | 9 | `grundlage-3x20-r20` → `puls-z2-75-4x15`; `grundlage-10000m-ut2` → `puls-z2-60-2x22` |
| `marathon-16-wochen` | 10 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `marathon-16-wochen` | 11 | `grundlage-2x30-r18` → `puls-entkopplung-2x30` |
| `marathon-16-wochen` | 12 | `grundlage-3x20-r20` → `puls-z2-75-4x15`; `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `masters-50plus-12-wochen` | 1 | `grundlage-3x10-r20` → `puls-einstieg-z2-40` |
| `masters-50plus-12-wochen` | 2 | `regeneration-20` → `puls-einstieg-regeneration-20` |
| `masters-50plus-12-wochen` | 4 | `grundlage-3x10-r20` → `puls-einstieg-deckel-5x5` |
| `masters-50plus-12-wochen` | 5 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-50` |
| `masters-50plus-12-wochen` | 8 | `schwelle-30-progressiv` → `watt-sweetspot-3x8`; `grundlage-locker-45` → `puls-einstieg-z2-50` |
| `masters-50plus-12-wochen` | 11 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `polarisiert-80-20-10-wochen` | 1 | `grundlage-3x20-r20` → `puls-z2-75-4x15`; `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `polarisiert-80-20-10-wochen` | 2 | `grundlage-2x30-r18` → `puls-entkopplung-2x25` |
| `polarisiert-80-20-10-wochen` | 3 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `polarisiert-80-20-10-wochen` | 5 | `grundlage-2x30-r18` → `puls-z2-60-2x22`; `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `polarisiert-80-20-10-wochen` | 6 | `langdistanz-60min` → `puls-progressiv-70`; `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `polarisiert-80-20-10-wochen` | 7 | `grundlage-2x30-r18` → `puls-z2-60-2x22` |
| `polarisiert-80-20-10-wochen` | 9 | `grundlage-3x20-r20` → `puls-entkopplung-2x25`; `grundlage-10000m-ut2` → `puls-z2-60-2x22` |
| `pete-artig-24-wochen` | 7 | `grundlage-8000m-steady-r22` → `puls-einstieg-z2-40` |
| `pete-artig-24-wochen` | 10 | `schwelle-3x2000` → `watt-over-under-3x2000m` |
| `pete-artig-24-wochen` | 11 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `pete-artig-24-wochen` | 14 | `schwelle-4x2000` → `watt-schwelle-3x12-95-100` |
| `pete-artig-24-wochen` | 15 | `grundlage-10000m-ut2` → `puls-einstieg-z2-50` |
| `pete-artig-24-wochen` | 17 | `grundlage-3x20-r20` → `puls-z2-75-4x15` |
| `pete-artig-24-wochen` | 19 | `grundlage-3x20-r20` → `puls-entkopplung-2x25` |
| `pete-artig-24-wochen` | 21 | `grundlage-12000m-ut2` → `puls-z2-60-2x22` |

**Offen (Entscheidung Falk)** – erledigt in Abschnitt 10
- ~~Ohne Pulsgurt zeigt eine `hrLead`-Phase heute weder Puls noch Tempoziel.~~ Seit da191ba Ersatz-Tempo im HUD; vor
  dem Start ein Hinweis mit „Trotzdem starten“ / „Pulsgurt verbinden“ (Abschnitt 10).
- ~~Hitze~~: Option „Heisser Tag? Puls-Variante wählen“ im Sommerhalbjahr (Abschnitt 10).

## 10. Sportmedizinische Punkte umgesetzt (29.11.2026)

Falk: „Setze die Punkte des Sportmediziners auf jeden Fall um.“ Quellen der Punkte: Abschnitt 9 und die Prüfungen in
`docs/plans-new/puls.md` und `schwellenprozent.md` (Programme) sowie `docs/design/metriken-medizin-review.md`
(Kennzahlen). Nicht umgesetzt (Entscheidung Falk): Vergleiche mit anderen, Einheiten aus Apple Health.

**1. Bestandsprogramme** (Regel: Einsteiger überwiegend Zone 1-2; Zone 4 bzw. über 100 % der Schwelle nur nach
≥ 10 min Einrudern und mit Pausen ≥ 50 % der Belastung, sonst entschärfen). 34 Programme geändert, ids unverändert;
Einzelheiten je Familie in `docs/plans-new/schwelle.md`, `intervalle.md`, `tests.md`, `grundlage.md`, Abschnitt
„Sportmedizinische Prüfung des Bestands (29.11.2026)“. Kurz:
- Einsteiger-Schwelle (`schwelle-einsteiger-3x5`, `schwelle-2x10`, `schwelle-einsteiger-3x1500`): Zone 4 → obere
  Zone 3, Einrudern 10 min, längere Pausen; `schwelle-30-progressiv` nur noch die letzten 5 min in Zone 4;
  `frequenzleiter-18-24` langsamer und überwiegend Zone 2.
- Einsteiger-Intervalle (`intervalle-einsteiger-*`, `sprint-einsteiger-8x20s`): Einrudern 10 min; Pausen passten schon.
- Fortgeschritten/Leistung: Einrudern 10 statt 5-8 min vor Zone 4/5 (Schwellenprogramme, Renntempo, `test-2000m`,
  `kurzintervalle-8x2`, `sprint-8x250`, `intervalle-40-20`, `intervalle-3x6-r26`); `langintervalle-4x4` Pause 1 → 2 min,
  `pyramide-1-2-3-4-3-2-1` Pausen halb so lang wie das Intervall.
- Generator der Intervall-Familie (`docs/plans-new/generators/gen_intervalle.py`) schreibt jetzt in den eigenen
  Ordner (vorher fest `~/Projects/…`) und überspringt die Markdown-Ausgabe, wenn `md_head.md` fehlt.

**Pläne**: Durch die längeren Einheiten verletzten zwei Wochen die Regeln des Prüfers; dort wurde je eine Einheit
getauscht (gleiche Intensität „hard“):

| Plan | Woche | vorher → nachher | Grund |
|---|---|---|---|
| `test-2000m-8-wochen-fortgeschritten` | 8 (Taper) | `langintervalle-4x4` → `renntempo-4x500-2000m` | 4 x 4 jetzt 37 min; letzte Taper-Woche muss ≥ 25 % unter dem Schnitt liegen. Renntempo-500er passen zur Woche vor dem Test. |
| `test-2000m-12-wochen-fortgeschritten` | 8 (leichtere Woche) | `langintervalle-4x4` → `intervalle-40-20` | Deload ≥ 25 % unter der Vorwoche; 40/20 hat weniger harte Minuten. |

Die SWAPS-Regeln gelten weiter (`gen_training_plans.py` läuft mit allen Prüfungen durch, `check_training_plans.py`:
18 Pläne, 0 Fehler, 0 Warnungen).

**2. Gesundheitsfragen vor harten Programmen**, **Tagesbefinden vor Tests**, **3. Hinweis ohne Pulsgurt**,
**4. Hitze-Variante**, **5. Puls wirkt unplausibel**: siehe docs/schwelle/SPEC.md 9.1 (Logik `StartSafety`,
`HeatVariant`, `HeartRateSafetyMonitor.implausible`, `WorkoutRecord.heartRateUnreliable`; App `RootView.nextStartGate`,
`StartSafetyViews.swift`). Der Coach spricht ohne Puls keine Puls-Ansagen (geprüft; zusätzlich vergisst `CoachState`
den Puls nach 10 s ohne Messwert, und die App gibt nur frische Gurtwerte an den Coach weiter, weil der Snapshot den
letzten Wert stehen lässt).

**6. Rampenrate**: Logik `MetricsTrend.rampHint` (Trainingsstand steigt zwei Wochen hintereinander um > 5 Punkte pro
Woche, bzw. > 3 bei Trainingsstand < 45) mit Feld `MetricsTrendResult.rampHint`; die Anzeige baut der Agent der
Kennzahlen-Screens.
