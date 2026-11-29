# Erweiterte Kennzahlen (Advanced Training Metrics) – Recherche und Auswahl

Stand 29.11.2026. Grundlage für `App/RowCoachKit/Sources/RowCoachKit/Metrics/` (Logik und Tests). Die Ansichten
entstehen erst nach abgenommenen Mockups (UX, Medizin, Leistungssport).

## Kurzfassung

- Es gibt kaum ruderspezifische Grenzwerte für Kennzahlen dieser Art. Fast alle Faustwerte kommen aus dem Radsport
  bzw. Laufen (Friel, Coggan, TrainingPeaks) oder aus der Klinik (Cole). In der App werden sie deshalb als
  **Analogie** gekennzeichnet (`MetricBands.isAnalogy`).
- Das Ergometer misst die Leistung direkt; nach der Concept2-Formel gilt P = 2,80 / (Tempo/500)³. Die Leistungsmodelle
  des Radsports (gewichtete Leistung, Intensität, Belastung, Critical Power) lassen sich daher sauber übertragen.
- Rudereigen sind:
  - Meter und Arbeit pro Schlag je Schlagzahlklasse;
  - die Einteilung (Split);
  - der Vergleich gleicher Intervallprogramme.
- Datenbasis je Fahrt (`Workout.swift`):
  - Zeitreihe mit etwa 1 Messwert pro Sekunde: Zeit, Distanz, Tempo, Schlagzahl, Leistung, Puls;
  - Splits, Programmphasen (`planPhases`), RR-Intervalle (optional) und die Anstrengung.
- Nicht vorhanden sind Kraftkurve, Schlaglänge und Widerstandsklappe. `RowingSnapshot.dragFactor` wird live gelesen, aber
  nicht in `WorkoutRecord` gespeichert. Die Widerstandsklappe pro Fahrt fehlt deshalb; sie wäre eine Erweiterung des
  Formats, um die sich die App kümmern müsste.

## Recherchewege

1. Zotero (`zrag`): dreimal versucht (search und semantic). Jedes Mal blockiert („Another Zotero API operation is still in
   progress“), danach Zeitüberschreitung. **Keine Zotero-Belege**, beim nächsten Durchgang nachholen.
2. Fundus (Projekt `rowcoach`):
   - vorhanden:
     - 1004 (Friel, Entkopplung), 1095 (Cole 1999), 1086 (Puls-Drift bei Flüssigkeitsverlust);
     - 1068 (Critical Power bei Ruderern), 2472 (Concept2-Pulszonen), 1035 (Seiler & Tønnessen 2009);
     - 1093 (Schlagzahl und Sauerstoffaufnahme am Ergometer), 1084 (Wirkungsgrad Rudern 20 %);
   - neu zurückgeschrieben (unverified):
     - 2482 (Performance Manager), 2483 (Intensitäts- und Belastungsbänder), 1006 (Friel, Efficiency Factor);
     - 1100 (Cole, Dublette zu 1095), 2484 (Ergometerphysik), 1101 (Jones et al. 2010);
   - Schwellenmodell und Paul's Law: `docs/schwelle/RECHERCHE.md`.
3. Web: TrainingPeaks-Artikel von Friel und Coggan, Cole et al. 1999 (NEJM), Physik des Ergometers (Dudhia, Oxford),
   Jones et al. 2010 (Critical Power).

## Allgemeine Regeln der Berechnung

- **Pausen und Stopps zählen nicht.**
  - Ein Messpunkt ist aktiv, wenn Schlagzahl > 0 oder Leistung > 0.
  - Jeder Messwert gilt bis zum nächsten, höchstens 5 s (wie `HeartRateZones.secondsPerZone` und `ThresholdSeries`);
    längere Lücken zählen nicht.
  - Die aktiven Abschnitte liegen auf einem 1-s-Raster über die reine Ruderzeit („Ticks“).
  - Ausnahme sind Leistungskurve und Bestmarken: Sie messen über die Uhrzeit, Pausen zählen dort mit 0 W, wie bei
    `BestEffortFinder`, damit Intervalle nie zu Dauerbestwerten werden.
- **Glättung:**
  - Nur die gewichtete Leistung und der Variationskoeffizient verwenden einen gleitenden 30-s-Mittelwert (Coggan).
  - Alles andere arbeitet mit den ungeglätteten 1-s-Werten bzw. mit Mittelwerten.
- **Fehlende Werte:** Jede Kennzahl ist optional (`MetricValue.unavailable(Grund)`). Die Gründe sind tooShort,
  noHeartRate, noThreshold, notSteady, tooIntense, structuredWorkout, tooShortDistance, noStrokeRate, noRecoveryPause,
  noZones, notEnoughEfforts und noIntervals.
- **Schwelle T:** die aktive Schwelle der App in Watt (etwa 30-min-Leistung, `docs/schwelle/SPEC.md`). Die Zonen in % von
  T sind 55/75/88/102 (`TrainingZones`).

## Kennzahlen je Fahrt

| Kennzahl (de / en) | Formel | Einheit | Mindestdaten | Faustwerte (Quelle) |
|---|---|---|---|---|
| Gewichtete Leistung / Weighted power | 30-s-Mittel → 4. Potenz → Mittel → 4. Wurzel | W | 5 min Ruderzeit | gleichmässig ≈ Mittel (Coggan; Begriff „Normalized Power“ ist ein Markenzeichen von TrainingPeaks, deshalb eigener Name) |
| Intensität zur Schwelle / Intensity vs. threshold | gewichtete Leistung / T | % von T | T, 5 min | < 75 % Erholung, 75–85 % Grundlage, 85–95 % Tempo bzw. Intervalle, 95–105 % Schwelle, 105–115 %, > 115 % (Coggan, Radsport) |
| Belastungspunkte / Load points | Stunden × Intensität² × 100 | Punkte | T, 5 min | < 150 niedrig, 150–300 mittel, 300–450 hoch, > 450 sehr hoch (Coggan, Radsport; Analogon zu „TSS“, ebenfalls Markenzeichen) |
| Leistung je Herzschlag / Work per heartbeat | gewichtete Leistung × 60 / mittlerer Puls | J pro Herzschlag | 10 min, Puls ≥ 80 % der Ruderzeit | kein absoluter Wert; Hauptwert ist die Abweichung vom eigenen Schnitt vergleichbarer Fahrten (Friels Efficiency Factor in physikalisch sauberer Einheit) |
| Puls-Drift (aerobe Entkopplung) / Heart-rate drift (aerobic decoupling) | (EF₁ − EF₂) / EF₁ × 100, EF = mittlere Leistung / mittlerer Puls je Hälfte | % | 5 min Einrudern weg, danach ≥ 20 min, Variabilitätsindex ≤ 1,10, Puls ≥ 80 %, unter 90 % T | < 5 % gut, 5–10 % mittel, > 10 % Hinweis; negativ = gut (Friel, Radsport bzw. Laufen) |
| Variationskoeffizient / Power variability | Standardabweichung / Mittel der 30-s-Mittel | % | 10 min | < 5 % sehr gleichmässig, 5–10 % gleichmässig, > 10 % wechselnd (eigene Einordnung) |
| Variabilitätsindex / Variability index | gewichtete / mittlere Leistung | – | 10 min | ≤ 1,10 gilt hier als gleichmässig (Friel verlangt „niedrigen VI“ ohne Zahl; eigene Grenze) |
| Einteilung / Pacing | Tempo 2. Hälfte − 1. Hälfte (nach Distanz, Ruderzeit) | s/500 m, % | frei gerudert, ≥ 1000 m | ± 1 % gleichmässig, sonst negativer bzw. positiver Split (eigene Einordnung) |
| Meter pro Schlag / Distance per stroke | Distanz / Schläge | m | 2 min, Schlagzahl | nur innerhalb einer Schlagzahlklasse vergleichen (< 20, 20–23, 24–27, 28–31, ≥ 32); physikalisch ≈ (P/2,8)^(1/3) × 60 / Schlagzahl, z. B. 2:00 /500 m bei 20 /min ≈ 12,5 m (Dudhia, Concept2-Formel) |
| Arbeit pro Schlag / Work per stroke | Leistung × 60 / Schlagzahl | J | wie oben | eigener Vergleich |
| Zeit in Leistungszonen / Time in power zones | 1-s-Leistung → Zone 1–5 | s | T | – |
| Zeit in Pulszonen / Time in heart-rate zones | gespeicherte Werte der Zusammenfassung | s | Puls | Concept2-Zonen (Fundus 2472) |
| Intensitätsbereiche / Intensity areas | locker = Zone 1–2, mittel = Zone 3–4, hart = Zone 5 nach Leistung; in Belastungsphasen eines Programms zählt das Phasenziel | s, Anteil locker | T (oder alles über Phasenziele) | etwa 80 % locker (Seiler & Tønnessen 2009, Fundus 1035) |
| Erholungspuls / Heart-rate recovery | Puls am Ende (Mittel der letzten 5 s) − Puls 55–60 s danach | bpm | Puls; Pause ≥ 60 s nach harter Belastung (≥ 2 min über 88 % T oder Phasenziel hart ab 60 s) | ≤ 12 bpm auffällig (Cole et al. 1999, klinisch, nach Belastungstest; kein Medizinwert; aktive Pausen getrennt ausgewiesen) |
| Leistungskurve / Power curve | beste mittlere Leistung über 10 s, 30 s, 1, 2, 3, 4, 10, 20, 30, 60 min | W | Fahrt länger als die Dauer | – |
| Intervalle / Intervals | je Wiederholung Watt, Tempo, Schlagzahl, Spitzen- und Mittelpuls; Abfall (erste − letzte) / erste | W, %, … | ≥ 2 Belastungsphasen ab 20 s | Vergleich mit den letzten 5 Fahrten desselben Programms; Plan gegen Ist je Phase liefert `IntervalEvaluation` |

### Begründungen und Grenzen

- **Leistung je Herzschlag statt „W pro Puls“:** W/(Schläge/min) entspricht W·min pro Schlag. Physikalisch richtig ist
  Arbeit je Herzschlag = W × 60 / Puls in J. Beispiel: 92 W bei 134 /min ≈ 41 J.
  - Der Wert hängt von Hitze, Ermüdung, Koffein, Tageszeit und Pulsgurt ab.
  - Friel verlangt deshalb vergleichbare Bedingungen.
  - Die App vergleicht nur gleichmässige, aerobe Einheiten (≥ 20 min, Variabilitätsindex ≤ 1,10, unter 85 % T;
    ohne T höchstens 10 % der Pulszeit in Zone 4–5) mit dem eigenen Schnitt der 90 Tage davor (mindestens 3 Fahrten).
- **Puls-Drift:**
  - Die Hälften teilen sich über die ausgewerteten Rudersekunden, nicht über die Uhrzeit; eine Pause verzerrt die
    Teilung also nicht.
  - Die ausgewerteten Abschnitte jeder Hälfte (`firstHalfSpans`/`secondHalfSpans`) kann die Ansicht markieren.
  - Friel nennt keine Mindestdauer, nur „vollständig aerob und gleichmässig“. 20 min nach dem Einrudern sind eine
    eigene, konservative Wahl, angelehnt an die gängige Praxis mit 1-h-Einheiten.
  - Über 90 % T keine Auswertung, weil die Entkopplung dann vor allem die Intensität misst.
  - Wärme und Flüssigkeitsverlust treiben die Drift: 1,1–4,2 % Gewichtsverlust hingen linear mit dem Pulsanstieg
    zusammen (r = 0,99; 8 Radfahrer, 2 h bei 33 °C; Fundus 1086). Bei warmem Raum oder ohne Trinken ist eine hohe Drift
    also kein Fitnessmangel.
- **Belastungspunkte:**
  - Gleiche Rechnung wie TSS, aber zur Schwelle T der App (etwa 30-min-Leistung statt FTP ≈ 60 min). Die Punkte
    liegen deshalb leicht unter denen von TrainingPeaks.
  - Ohne T keine Punkte. Die Ansicht muss sagen, dass Fahrten ohne Schwelle fehlen (`missingThreshold`).
- **Erholungspuls:**
  - Der Grenzwert von Cole stammt aus Belastungstests von Patienten (2428 Erwachsene, Durchschnittsalter 57).
  - Für Sportler ist der eigene Trend aussagekräftiger.
  - Gemessen wird nur nach harten Abschnitten und immer gleich (60 s), sonst kein Wert.
- **Meter pro Schlag:** ein Schlagzahl-Tempo-Profil, kein Technikmass. Das Gerät misst die Distanz über das Schwungrad,
  nicht über die Schlaglänge, und die Widerstandsklappe verschiebt den Wert.
- **Intensitätsbereiche:**
  - In Belastungsphasen mit Ziel zählt das Phasenziel (`WorkoutPhase.intensity()`), weil der Puls nachläuft und kurze
    harte Stücke nach Leistung oder Puls zu niedrig landen.
  - Pausen ohne Rudern zählen nicht.

## Kennzahlen über Zeiträume (Woche, Monat, 3 Monate, Jahr)

| Kennzahl | Berechnung | Mindestdaten | Faustwerte (Quelle) |
|---|---|---|---|
| Leistung je Herzschlag im Verlauf | je vergleichbare Einheit, Abweichung vom Schnitt der 90 Tage davor, Steigung (J je Woche, lineare Regression) | Abweichung ab 3 Vergleichsfahrten, Steigung ab 3 Punkten | steigend = aerob fitter (Friel) |
| Puls-Drift im Verlauf | je auswertbare Einheit, Prüfung „unter 90 % T“ mit der Schwelle zum Datum | wie je Fahrt | sinkend bei gleicher Leistung = Fortschritt |
| Belastungspunkte je Woche | Summe Ergometer plus andere Quellen (`ExternalLoad`) | T | – |
| Trainingsstand / Ermüdung / Frische (Code: fitness/fatigue/form) | exponentiell gewichtete Mittel der Tagespunkte: Stand_d = Stand_{d−1} + (Last_d − Stand_{d−1})(1 − e^(−1/42)), Ermüdung mit 7 Tagen, Frische_d = Stand_{d−1} − Ermüdung_{d−1} | sicher ab 42 Tagen Verlauf (`fitnessReliable`) | Frische < −10 müde, −10…+10 neutral, > +10 frisch (Coggan) |
| Rampenrate | Änderung des Trainingsstands je Woche (je Kalenderwoche und über die letzten 4 Wochen) | 28 Tage | über 5–7 Punkte/Tag je Woche, 4 Wochen oder länger, oft Krankheit oder Überlastung (Coggan) |
| Zeit in Puls- und Leistungszonen je Woche | Summen; Leistungszonen aus einem 10-W-Histogramm je Fahrt (Klassenmitte, ± 5 W) | – | – |
| Intensitätsbereiche je Woche und Zeitraum | wie je Fahrt, Anteil locker | – | etwa 80 % locker (Seiler) |
| Meter und Arbeit pro Schlag je Schlagzahlklasse | je Fahrt und Klasse (≥ 60 s in der Klasse) | – | – |
| Bestwerte im Zeitraum | Bestmarken 500 m bis Marathon, 30 und 60 min; Leistungskurve; beste 20-min-Leistung; beste Leistung je Herzschlag; kleinste Puls-Drift; meiste Punkte je Fahrt und je Woche | – | – |
| Critical Power (CP) und Arbeitsvorrat W′ | lineares Modell Arbeit = W′ + CP × t über die Bestwerte 3–20 min, mit Standardfehlern und R² | ≥ 3 Punkte, längste Dauer ≥ 3 × kürzeste | gilt nur mit echten Maximalleistungen (Jones et al. 2010). Am Ruderergometer bestimmt: CP aus 3 Konstantlasttests 272 ± 30 W bei 18 trainierten Ruderern, ≈ Endleistung eines 3-min-All-out-Tests (Fundus 1068, Eur J Appl Physiol 2012) |
| 2000-m-Prognose | je Bestwert 3–60 min Schwelle T = P × (t/1800)^b (Schwellenprofil, b = 0,15), die höchste zählt → gleichwertige 2000-m-Zeit (`ThresholdMath.equivalentBest2k`); Spanne mit b ± 0,05 | ein Bestwert 3–60 min | Spanne eng, wenn der Bestwert nahe an 6–8 min liegt; zu langsam, wenn kein Maximaltest dabei war |

Für die Einordnung „Bereit für den Test“ liefert die Logik die Bausteine; die Einordnung selbst macht die Ansicht:

- Frische heute (`MetricsTrendResult.today`);
- Rampenrate;
- Steigung der Leistung je Herzschlag;
- Puls-Drift im Verlauf.

### Schwelle zum Datum

`MetricsTrend.compute` nimmt die Schwelle als Funktion des Datums. Das Schwellenprofil speichert heute nicht, seit wann
eine Schätzung aktiv war; die App gibt deshalb vorerst die aktive Schwelle für alle Fahrten (so macht es TrainingPeaks
ohne gepflegte FTP-Historie). Eine Historie der Aktivierungen wäre ein späterer Schritt.

### Leistung im Verlauf

- Die Zeitreihe jeder Fahrt wird einmal gelesen und zu `RideMetricsDigest` verdichtet. Der Digest ist Codable und hat
  eine `formatVersion`.
- Alles, was von der Schwelle abhängt, rechnet `MetricsTrend` erst beim Auswerten. Der Zwischenspeicher bleibt deshalb
  gültig, wenn sich T ändert.
- Die App kann die Digests wie die `RideDigest`s in `HomeModel` im Hintergrund bauen und im Speicher oder als JSON
  halten.

### Belastung aus anderen Quellen

- Trainingsstand und Ermüdung stimmen nur, wenn alle Einheiten erfasst sind (Wasser, andere Sportarten).
- Schnittstelle: `ExternalLoad(date, points, source)`.
- Hilfsformel nach Puls: Punkte = Stunden × ((Puls − Ruhe) / (Schwellenpuls − Ruhe))² × 100, begrenzt auf 1,5. Das ist
  eine eigene Näherung, ähnlich TRIMP (Banister) bzw. puls-basierten Belastungspunkten; 1 h am Schwellenpuls = 100.

## Bewusst weggelassen

- **HRV, DFA-alpha1:** fürs Rudern nicht validiert (`docs/schwelle/RECHERCHE.md`, Rogers et al. 2021 nur Laufband;
  Atmung im Schlagrhythmus ungeprüft). Liegt in `Threshold/DFAAlpha1.swift` schon als experimentell vor.
- **Kraftkurve, Peak Force, Schlaglänge, Durchzug-/Freilaufverhältnis:** keine Daten.
- **Widerstandsklappe je Fahrt:** nicht gespeichert (siehe oben).
- **Kalorien:** schon vorhanden (`RowingEnergy`).
- **Pacing-Index über Splits:** deckt die Einteilung nach Hälften ab; mehr Teilstücke nur auf Wunsch.
- **Schlagzahl-Effizienz als eigene Zahl:** steckt in Meter bzw. Arbeit pro Schlag je Klasse.

## Offene Punkte

- Zotero-Recherche nachholen (rudereigene Belege zu Puls-Drift, Erholungspuls bei Ruderern, Critical Power am
  Ergometer).
- Ruderspezifische Faustwerte fehlen fast überall. Die Grenzen sind Analogien und mit Gutachtern zu prüfen.
- Historie der Schwelle für Belastungspunkte älterer Fahrten.
- Widerstandsklappe in `WorkoutRecord` aufnehmen (Formatänderung).
- Ansichten nach den Mockups; Texte dann über `Localizable.xcstrings` (de/en).

## Quellen

- Friel, J.: Efficiency Factor and Decoupling. TrainingPeaks, 07.12.2011.
  https://www.trainingpeaks.com/learn/articles/efficiency-factor-and-decoupling/
- Friel, J.: Aerobic Endurance and Decoupling. TrainingPeaks, 2008 (Fundus 1004).
  https://www.trainingpeaks.com/learn/articles/aerobic-endurance-and-decoupling/
- Coggan, A.: Normalized Power, Intensity Factor and Training Stress Score. TrainingPeaks, 10.02.2016.
  https://www.trainingpeaks.com/learn/articles/normalized-power-intensity-factor-training-stress/
- Coggan, A.: The Science of the TrainingPeaks Performance Manager. TrainingPeaks, 29.06.2022.
  https://www.trainingpeaks.com/learn/articles/the-science-of-the-performance-manager/
- Allen, H.; Coggan, A.: Training and Racing with a Power Meter, 2006 (30-s-Mittel, 4. Potenz; hier nach Sekundärquellen,
  nicht am Buch geprüft).
- Calvert, T. W.; Banister, E. W.; Savage, M. V.; Bach, T.: A Systems Model of the Effects of Training on Physical
  Performance. IEEE Trans. Syst. Man Cybern. SMC-6(2), 1976, 94–102 (Impuls-Antwort-Modell).
- Fundus 1068: Determination of critical power in trained rowers using a three-minute all-out rowing test. Eur J Appl
  Physiol, 2012. https://doi.org/10.1007/s00421-011-2081-2
- Fundus 1086: Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise. J Appl Physiol,
  1992. https://doi.org/10.1152/jappl.1992.73.4.1340
- Cole, C. R. et al.: Heart-rate recovery immediately after exercise as a predictor of mortality. N Engl J Med 341,
  1999, 1351–1357. https://pubmed.ncbi.nlm.nih.gov/10536127/
- Jones, A. M.; Vanhatalo, A.; Burnley, M.; Morton, R. H.; Poole, D. C.: Critical power: implications for determination of
  V̇O₂max and exercise tolerance. Med Sci Sports Exerc 42(10), 2010, 1876–1890.
- Seiler, S.; Tønnessen, E.: Intervals, Thresholds, and Long Slow Distance. Sportscience 13, 2009 (Fundus 1035).
- Dudhia, A.: The Physics of Ergometers (P = 2,8 u³; Energie pro Schlag). University of Oxford.
  https://eodg.atm.ox.ac.uk/user/dudhia/rowing/physics/ergometer.html
- Concept2: Heart Rate Training with Your Concept2 Erg, 2025 (Fundus 2472).
- Schwellenmodell, Paul's Law, Exponent b = 0,15 (Spanne aus Daten 0,12–0,16): `docs/schwelle/RECHERCHE.md`.
