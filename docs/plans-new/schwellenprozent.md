# Familie `schwellenprozent`: Programme mit Zielen in Prozent der Schwellenleistung

Stand 29.11.2026. 15 neue Programme (ids `watt-…`), alle mit Ziel in % der Schwellenleistung T (Watt, wie FTP beim
Radfahren) und dem neuen Tag `power-based`. Maschinenlesbar in `docs/plans-new/schwellenprozent.json` (Format wie
`App/RowCoach/Resources/plans.json`, Phasen ausgerollt, zusätzlich die Felder `powerPctMin/Max` aus
`docs/schwelle/SPEC.md` 3.1). Erzeugt mit einem Skript im Scratchpad (nicht im Repo, Auftrag: nur diese zwei Dateien).

## Wann Watt und Schwellenprozent beim Rudern sinnvoll sind

- **Watt und Tempo sind auf dem Concept2 gleichwertig.** Der PM5 rechnet beides aus derselben Messung um:
  Watt = 2,80 / (Tempo/500)³. Wer ein Tempo hält, hält auch eine Leistung. Es gibt also keine „genauere“ Messung,
  nur eine bessere Rechengrösse.
- **Watt ist linear, Tempo nicht.** Concept2: Watt „increase in a consistent, linear way“. Von 2:30 auf 2:00 sind es
  rund 100 W (104 → 203 W), von 2:00 auf 1:45 nochmals rund 100 W, obwohl man nur halb so viel Zeit gewinnt. Eine
  feste Sekundenzahl bedeutet deshalb je nach Grundtempo eine andere Belastung: +10 s/500 m sind für einen
  1:40-Ruderer etwa 75 % seiner 2k-Watt, für einen 2:30-Ruderer etwa 82 % (RECHERCHE 3.3).
- **Prozente lassen sich nur in Watt sauber rechnen.** „90 % der Schwelle“ ist in Watt eine Multiplikation. Beim
  Tempo braucht es eine Kubikwurzel: p(x) = p(T) · (x/100)^(−1/3). Stufen in 5-%-Schritten, Over-Unders mit 95/105 %
  und Sweet Spot mit 88–94 % sind deshalb in Watt gedacht. Als Tempo-Sekunden lassen sie sich nur für ein einziges
  Grundtempo richtig angeben.
- **Die Ziele passen sich der Schwelle an.** Ändert sich T nach einem Test oder einer Eingabe, verschieben sich alle
  Ziele dieser Programme im gleichen Verhältnis. Ein Programm passt damit für Einsteiger mit 120 W ebenso wie für
  Leistungsruderer mit 300 W, ohne dass man Sekunden umrechnen muss.
- **Wann Tempo trotzdem besser ist:** bei Rennvorbereitung und Ranglistenstücken. Dort zählt die Zeit über die
  Distanz, und Ziel-Splits sind die natürliche Sprache (Familien `tests`, Wettkampf). Auch Sprints und All-out-Stücke
  brauchen kein Prozentziel.
- **Grenzen:** Die Prozente stimmen nur so gut wie T. Nach SPEC 2.2 liegt die Unsicherheit je nach Quelle bei 3–15 %.
  Bei sehr kurzen Stücken (unter 1 min) und am Anfang jedes Intervalls schwankt die Watt-Anzeige, bis die Leistung
  stabil ist. Die Watt-Ampel (± 5 %, SPEC 4.1) sollte das berücksichtigen.

## Methode

- **Zotero (`zrag search`, `zrag semantic`):** nicht nutzbar. Bei vier Versuchen über rund 15 min (Stichworte: sweet spot,
  rowing ergometer power zones, over-under, low stroke rate, threshold interval) meldete der Server jedes Mal
  „Another Zotero API operation is still in progress“ (vermutlich parallele Agenten). Deshalb steht bei allen Quellen
  `zotero: null`.
- **Fundus (Projekt `rowcoach`):** vorhanden und verwendet: Wolfson-Bänder (fact 2420), Friel/Coggan-Zonen
  (practice 997), World Rowing Testdistanzen in % der 2k-Watt (observation 22437), Seiler & Tønnessen 2009 (study 1035),
  Concept2-Schlagzahlbereiche (fact 2437), Concept2-2k-Pläne (practice 976, 983), Ingham 2002 (study 1075).
- **Web:** Concept2 „Training with Watts“ (2025) und „Rowing Stroke Rate Explained“ (gelesen), BikeRadar zu Sweet
  Spot (gelesen), Seiler et al. 2013 und Bossi et al. 2020 (Abstracts über PubMed/Repositorien), Nakamura et al. 1989
  (J-STAGE-Abstract), Row Nation (Rowing Australia) „Why elite rowers train by watts“ (gelesen, ohne Autor; nur
  Hintergrund, keine Prozentziele).
- **Nicht abrufbar oder nicht vorhanden:** Die GB-Rowing-Trainingsmatrix leitet auf die Startseite um. Weder die
  TrainingPeaks-Planseite noch der TrainerRoad-Blog zu Sweet Spot enthalten eine Definition in % FTP; als Beleg dient
  deshalb die Sekundärquelle BikeRadar. Für das Rudern habe ich **keine Primärquelle für Sweet Spot oder Over-Unders**
  und **keine Trainingsstudie zu fester Leistung bei wechselnder Schlagzahl** gefunden. Diese Formen sind aus dem
  Radsport übertragen und als „angepasst“ gekennzeichnet. Die Coggan-Zonen dienen nur als Analogie: Rudern ist eine
  Ganzkörperbelastung, und Prozentgrenzen aus dem Radsport sind dafür nicht validiert.
- **Lokales Modell:** nicht verwendet. Die Übersetzungen de→en waren kurz und schneller direkt geschrieben.

## Zonen, Prozente und Tempo-Rückfall

- **Leistungszonen** nach SPEC 4.1 (in % T): 1 Regeneration < 55 · 2 Grundlage UT2 55–75 · 3 UT1 75–88 · 4 Schwelle AT
  88–102 · 5 über der Schwelle TR/AN > 102. Diese Grenzen sind aus den Ruderbändern in % der 2k-Watt (ISS) mit
  T ≈ 0,80 × 2k-Watt umgerechnet. Sie decken sich fast mit Coggan (55/75/90/105/120 % FTP). Sweet Spot = 88–94 %
  (Radsport, Coggan-Konzept, Sekundärquelle); VO2max-Bereich = 105–120 % (Coggan-Zone 5, Analogie).
- **`hrZone`** = Zone der Leistungsmitte nach dieser Tabelle. Die Zählung 1–5 ist dieselbe wie im Concept2-Modell
  (% HFmax: 1 < 60–65, 2 65–75, 3 75–80/85, 4 80/85–90, 5 > 90); ausgewertet wird mit dem Pulsmodell aus SPEC 4.2.
  Ausnahme sind kurze Belastungen über 102 % (≤ 3 min) und die ruhigen 85–90-%-Minuten in Wechselformen. Dort steht
  Zone 4, weil der Puls verzögert reagiert. Das ist bei den Programmen vermerkt.
- **Tempo-Rückfall:** Jede Phase mit Fahrt (auch Einrudern, aktive Pausen und Ausrudern) hat zusätzlich
  `paceOffsetMinS/MaxS` für Nutzer ohne Schwellenprofil und für alte App-Versionen. Gerechnet ist mit
  Referenzsplit 2:00 = 2k 8:00 → T = 166,1 W (SPEC 2.1): Offset(x) = 500 · (2,80 / (166,1 · x/100))^(1/3) − 120 s,
  gerundet. `powerPctMax` ergibt `paceOffsetMinS` (schneller), `powerPctMin` ergibt `paceOffsetMaxS`. Beispiele:
  100 % → +8 s, 90 % → +13 s, 75 % → +21 s, 110 % → +4 s, 120 % → +1 s. Im Feld `evidence` steht dazu jeweils
  „abgeleitet“.
- **Standardphasen:** Einrudern 10 min (50/45–70 bzw. 75 %, bei harten Einheiten mit 3 kurzen Antritten; Concept2:
  5–10 min steigernd). Aktive Pause 45–55 % bei Schlagzahl 16–20. Ausrudern 5 min bei 40–50 %.
- **Abgrenzung zu den 116 vorhandenen Programmen:** Die vorhandenen Programme habe ich über ihre Tempo-Offsets in
  % der Schwelle umgerechnet. Keines der neuen Programme kopiert ein bestehendes Schwellenprogramm. Bewusst
  weggelassen ist ein 2 x 20 min, weil `schwelle-2x20-r22` umgerechnet schon etwa 86–92 % der Schwelle trifft und
  damit Sweet Spot ist. Statt 2 x 20 gibt es 3 x 12 bei 95–100 % und 3 x 15 Sweet Spot.

## Fundus

Neu zurückgeschrieben (Projekt `rowcoach`, alle `unverified`): fact 2474 (Concept2: Watt linear, Watt-Workouts),
fact 2473 (Sweet Spot 88–93 % FTP, BikeRadar), study 1091 (Seiler et al. 2013, 4 x 8 min), study 1092 (Bossi et al.
2020, wechselnde Leistung), study 1093 (Nakamura et al. 1989, Schlagzahl und Sauerstoffaufnahme).

## Übersicht

| id | Name | Kategorie | Niveau | Arbeit | ca. Dauer |
|---|---|---|---|---|---|
| `watt-stufen-60-75` | Leistungsstufen 60-65-70-75 % der Schwelle | Grundlage | Einsteiger | 32 min | 42 min |
| `watt-10000m-stufen-65-85` | 10 000 m in Stufen von 65 bis 85 % der Schwelle | Grundlage | Fortgeschritten | 10000 m | 62 min |
| `watt-60min-sweetspot-einschuebe` | 60 min bei 70-75 % mit 4 x 6 min bei 88-92 % der Schwelle | Langdistanz | Leistung | 60 min | 75 min |
| `watt-tempowechsel-gleiche-leistung` | Schlagzahl 18-22-26 bei gleichen 68-72 % der Schwelle | Technik & Rhythmus | Einsteiger | 18 min | 25 min |
| `watt-kraft-r18-5x5-85-90` | Kraftausdauer 5 x 5 min, Schlagzahl 18, bei 85-90 % der Schwelle | Schwelle | Fortgeschritten | 25 min | 48 min |
| `watt-sweetspot-3x8` | Sweet Spot 3 x 8 min bei 88-92 % der Schwelle | Schwelle | Fortgeschritten | 24 min | 45 min |
| `watt-sweetspot-3x15` | Sweet Spot 3 x 15 min bei 88-94 % der Schwelle | Schwelle | Fortgeschritten | 45 min | 68 min |
| `watt-schwelle-3x12-95-100` | Schwelle 3 x 12 min bei 95-100 % der Schwelle | Schwelle | Fortgeschritten | 36 min | 59 min |
| `watt-schwelle-treppe-90-105` | Schwellentreppe 2 x 16 min: 90-95-100-105 % der Schwelle | Schwelle | Leistung | 32 min | 52 min |
| `watt-over-under-3x2000m` | Over-Under 3 x 2000 m: je 500 m bei 95 und 105 % der Schwelle | Schwelle | Fortgeschritten | 6000 m | 49 min |
| `watt-vo2-treppe-105-120` | VO2max-Treppe 4 x 4 min: 105-110-115-120 % der Schwelle | Intervalle | Fortgeschritten | 16 min | 40 min |
| `watt-vo2-5x1200m-105-110` | 5 x 1200 m bei 105-110 % der Schwelle | Intervalle | Leistung | 6000 m | 52 min |
| `watt-vo2-wechsel-115-85` | Wechselintervalle 3 x 8 min: 1 min 115-120 %, 1 min 85-90 % der Schwelle | Intervalle | Leistung | 24 min | 47 min |
| `watt-einstieg-4x3-100-105` | Erster Schritt über die Schwelle: 4 x 3 min bei 100-105 % | Intervalle | Fortgeschritten | 12 min | 33 min |
| `watt-tempo-erhalt-schwelle-4x6` | Gleiche Leistung, andere Schlagzahl: 4 x 6 min bei 90-95 % der Schwelle | Technik & Rhythmus | Leistung | 24 min | 45 min |

Die ca. Dauer gilt für den Referenzsplit 2:00 (2k 8:00); Distanzprogramme dauern bei anderen Schwellen entsprechend länger oder kürzer.

## Leistungsstufen 60-65-70-75 % der Schwelle (`watt-stufen-60-75`)

Vier Stufen zu 8 Minuten ohne Pause, jede 5 % der Schwelle höher: von ganz locker bis an den oberen Rand der Grundlage.

- **Zweck:** Grundlage UT2, ruhig steigernd; lernt Leistungsstufen am Monitor zu treffen (Puls ca. 65-75 % HFmax, Pulszone 2)
- **Niveau / Kategorie:** Einsteiger / Grundlage, Tags: easy, aerobic, progressive, ladder, beginner-friendly, power-based
- **Belegstatus:** angepasst: Zonengrenzen 55/75 % der Schwelle nach SPEC 4.1 (Ruderbänder in % 2k-Watt umgerechnet, deckt sich mit Coggan-Zone 2 als Analogie); Stufenform eigene Zusammenstellung; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: Die vorhandenen Grundlage-Programme laufen gleichmässig im UT2-Tempo. Hier steigt die Leistung in 5-%-Schritten; über Watt ist jede Stufe für alle Niveaus gleich schwer, über Tempo-Sekunden wäre sie für langsame Ruderer zu klein und für schnelle zu gross.
- **Quellen:**
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - guyru.github.io: Rowing training bands calculator: bands in % of 2k watts after Indoor Sports Services 'Interactive 2000m Programme' (UT2 45-60, UT1 60-70, AT 70-80, TR 80-105, AN 105-115 %); reconstruction, secondary source, https://guyru.github.io/calculators/rowing-training-bands-calculator.html
  - Wolfson College Boat Club, University of Cambridge: Erging (Wolfson College Boat Club training guide): UT2/UT1/AT/TR/AN by heart rate reserve, endurance at 18-20 spm, sessions 60-90 min in blocks of 20-30 min, https://www.wolfson.cam.ac.uk/sites/default/files/2019-11/wcbc_erging_0.pdf (2019)
  - Sportscience: Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13:32-53 (elite rowers: most volume below 2 mmol/l), https://sportsci.org/2009/ss.htm (2009)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 5:00 min | 45–55 | +36..+47 | 18-20 | 1 | Einrudern 5 min ganz locker (45–55 % der Schwelle) |
| Belastung | 8:00 min | 58–62 | +30..+34 | 18-20 | 2 | 8 min bei 58–62 % der Schwelle, Schlagzahl 18-20 |
| Belastung | 8:00 min | 63–67 | +27..+30 | 18-22 | 2 | 8 min bei 63–67 % der Schwelle, Schlagzahl 18-22 |
| Belastung | 8:00 min | 68–72 | +23..+26 | 20-22 | 2 | 8 min bei 68–72 % der Schwelle, Schlagzahl 20-22 |
| Belastung | 8:00 min | 73–77 | +20..+22 | 20-24 | 3 | 8 min bei 73–77 % der Schwelle, Schlagzahl 20-24 |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## 10 000 m in Stufen von 65 bis 85 % der Schwelle (`watt-10000m-stufen-65-85`)

10 000 m am Stück, alle 2000 m 5 % der Schwelle mehr Leistung: von Grundlage bis an die Schwelle heran.

- **Zweck:** Grundlage UT2 bis UT1, progressiv, negativer Split über die Leistung (Puls ca. 65-85 % HFmax, Pulszone 2-3)
- **Niveau / Kategorie:** Fortgeschritten / Grundlage, Tags: moderate, aerobic, progressive, negative-split, power-based
- **Belegstatus:** angepasst: Zonen nach SPEC 4.1 (Ruderbänder ISS in % der Schwelle umgerechnet; Coggan als Analogie); 2000-m-Stufen eigene Zusammenstellung; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `grundlage-10000m-ut2` bleibt gleichmässig in UT2, `schwelle-6000-negativ` endet an der Schwelle. Hier 10 km mit fünf festen Leistungsstufen; die letzte Stufe (85 %) liegt am oberen Rand von UT1.
- **Quellen:**
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - guyru.github.io: Rowing training bands calculator: bands in % of 2k watts after Indoor Sports Services 'Interactive 2000m Programme' (UT2 45-60, UT1 60-70, AT 70-80, TR 80-105, AN 105-115 %); reconstruction, secondary source, https://guyru.github.io/calculators/rowing-training-bands-calculator.html
  - World Rowing: Using the indoor rower for testing: why do we test different distances? (60 min ~76 %, 6000 m ~85 % of 2000 m watts), https://worldrowing.com/2019/11/26/using-the-indoor-rower-for-testing-why-test-different-distances/ (2019-11-26)
  - Wolfson College Boat Club, University of Cambridge: Erging (Wolfson College Boat Club training guide): UT2/UT1/AT/TR/AN by heart rate reserve, endurance at 18-20 spm, sessions 60-90 min in blocks of 20-30 min, https://www.wolfson.cam.ac.uk/sites/default/files/2019-11/wcbc_erging_0.pdf (2019)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 45–70 | +24..+47 | 18-22 | 2 | Einrudern 10 min: locker, bis 70 % der Schwelle steigern |
| Belastung | 2000 m | 63–67 | +27..+30 | 18-20 | 2 | 2000 m bei 63–67 % der Schwelle, Schlagzahl 18-20 |
| Belastung | 2000 m | 68–72 | +23..+26 | 18-20 | 2 | 2000 m bei 68–72 % der Schwelle, Schlagzahl 18-20 |
| Belastung | 2000 m | 73–77 | +20..+22 | 20-22 | 3 | 2000 m bei 73–77 % der Schwelle, Schlagzahl 20-22 |
| Belastung | 2000 m | 78–82 | +17..+19 | 20-22 | 3 | 2000 m bei 78–82 % der Schwelle, Schlagzahl 20-22 |
| Belastung | 2000 m | 83–87 | +14..+16 | 22-24 | 3 | 2000 m bei 83–87 % der Schwelle, Schlagzahl 22-24 |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## 60 min bei 70-75 % mit 4 x 6 min bei 88-92 % der Schwelle (`watt-60min-sweetspot-einschuebe`)

Eine Stunde am Stück in der Grundlage, darin viermal 6 Minuten im Sweet Spot knapp unter der Schwelle. Zurück auf Grundlage, ohne anzuhalten.

- **Zweck:** Langdistanz UT2/UT1 mit Schwellenreizen; Ausdauer und Leistung unter Ermüdung (Puls ca. 70-88 % HFmax, Pulszone 2-4)
- **Niveau / Kategorie:** Leistung / Langdistanz, Tags: moderate, aerobic, threshold, power-based
- **Belegstatus:** angepasst: lange Grundlage in Blöcken (Wolfson, 60-90 min) mit Sweet-Spot-Einschüben (Radsport, Coggan-Konzept 88-93 % FTP, als Analogie); Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `langdistanz-60min` ist gleichmässig. Hier werden die Wechsel zwischen 70-75 % und 88-92 % geübt, ohne anzuhalten. Rund 24 min im Sweet Spot in einer langen Einheit.
- **Quellen:**
  - Wolfson College Boat Club, University of Cambridge: Erging (Wolfson College Boat Club training guide): UT2/UT1/AT/TR/AN by heart rate reserve, endurance at 18-20 spm, sessions 60-90 min in blocks of 20-30 min, https://www.wolfson.cam.ac.uk/sites/default/files/2019-11/wcbc_erging_0.pdf (2019)
  - Sportscience: Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13:32-53 (elite rowers: most volume below 2 mmol/l), https://sportsci.org/2009/ss.htm (2009)
  - BikeRadar: Sweetspot training: the most bang for your training buck? (88-93 % FTP after Coggan; 3 x 10 and 2 x 20 min at 90 % FTP; cycling, secondary source), https://www.bikeradar.com/advice/fitness-and-training/sweet-spot-training-for-cyclists (2023-04-01)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 45–70 | +24..+47 | 18-22 | 2 | Einrudern 10 min: locker, bis 70 % der Schwelle steigern |
| Belastung | 12:00 min | 70–75 | +21..+24 | 20-22 | 2 | 12 min bei 70–75 % der Schwelle, ruhig |
| Belastung | 6:00 min | 88–92 | +12..+14 | 22-24 | 4 | 6 min Sweet Spot bei 88–92 % der Schwelle |
| Belastung | 6:00 min | 70–75 | +21..+24 | 20-22 | 2 | 6 min zurück auf 70–75 % der Schwelle, ohne anzuhalten |
| Belastung | 6:00 min | 88–92 | +12..+14 | 22-24 | 4 | 6 min Sweet Spot bei 88–92 % der Schwelle |
| Belastung | 6:00 min | 70–75 | +21..+24 | 20-22 | 2 | 6 min zurück auf 70–75 % der Schwelle, ohne anzuhalten |
| Belastung | 6:00 min | 88–92 | +12..+14 | 22-24 | 4 | 6 min Sweet Spot bei 88–92 % der Schwelle |
| Belastung | 6:00 min | 70–75 | +21..+24 | 20-22 | 2 | 6 min zurück auf 70–75 % der Schwelle, ohne anzuhalten |
| Belastung | 6:00 min | 88–92 | +12..+14 | 22-24 | 4 | 6 min Sweet Spot bei 88–92 % der Schwelle |
| Belastung | 6:00 min | 70–75 | +21..+24 | 20-22 | 2 | 6 min zurück auf 70–75 % der Schwelle, ohne anzuhalten |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Schlagzahl 18-22-26 bei gleichen 68-72 % der Schwelle (`watt-tempowechsel-gleiche-leistung`)

Zweimal je 3 Minuten bei Schlagzahl 18, 22 und 26, die Leistung bleibt immer gleich. Man lernt, den Druck pro Schlag der Schlagzahl anzupassen.

- **Zweck:** Technik und Rhythmus in der Grundlage UT2: Druck pro Schlag steuern, Leistung halten (Puls ca. 65-75 % HFmax, Pulszone 2)
- **Niveau / Kategorie:** Einsteiger / Technik & Rhythmus, Tags: easy, technique, aerobic, rate-ladder, beginner-friendly, time-efficient, power-based
- **Belegstatus:** angepasst: Schlagzahlbereiche nach Concept2; feste Leistung bei wechselnder Schlagzahl als eigene Übungsform (Watt-Anzeige als Ziel nach Concept2 'Training with Watts'); keine Studie zu genau dieser Form; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `frequenzleiter-18-24` und `schwelle-frequenzstufen-3x9` werden mit der Schlagzahl schneller. Hier bleibt die Leistung gleich: bei Schlagzahl 18 braucht jeder Schlag mehr Druck, bei 26 weniger. Mit Tempo-Zielen geht das zwar auch (Watt und Tempo sind auf dem Concept2 gleichwertig), aber die Watt-Anzeige reagiert direkter und das Prozentziel passt für alle Niveaus.
- **Quellen:**
  - Concept2: Rowing Stroke Rate Explained (18-22 spm: technique, rhythm, feels like strength work; long hard workouts at this rate not recommended), https://www.concept2.com/news/rowing-stroke-rate-explained (2017-12-01)
  - Concept2: Training with Watts on Your Concept2 Erg (watts rise linearly; 2:30 -> 2:00 and 2:00 -> 1:45 each cost about 100 W; watt-based workouts), https://www.concept2.com/blog/training-with-watts-on-your-concept2-erg (2025-08-21)
  - Japanese Society of Physical Fitness and Sports Medicine: Determinants of exercise intensity using a rowing ergometer (Nakamura, Tamaki, Tomita, Muraoka), Jpn J Phys Fitness Sports Med 38:55-63, doi:10.7600/jspfsm1949.38.55 (oxygen uptake rises with stroke rate; abstract), https://doi.org/10.7600/jspfsm1949.38.55 (1989)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 4:00 min | 45–60 | +32..+47 | 18-22 | 2 | Einrudern 4 min locker, bis 60 % der Schwelle |
| Belastung | 3:00 min | 68–72 | +23..+26 | 18-18 | 2 | 3 min Schlagzahl 18 bei 68–72 % der Schwelle: lange, kräftige Schläge, viel Zeit beim Vorrollen |
| Belastung | 3:00 min | 68–72 | +23..+26 | 22-22 | 2 | 3 min Schlagzahl 22 bei 68–72 % der Schwelle: mittlerer Druck |
| Belastung | 3:00 min | 68–72 | +23..+26 | 26-26 | 2 | 3 min Schlagzahl 26 bei 68–72 % der Schwelle: leichtere Schläge, Watt nicht steigen lassen |
| Belastung | 3:00 min | 68–72 | +23..+26 | 18-18 | 2 | 3 min Schlagzahl 18 bei 68–72 % der Schwelle: lange, kräftige Schläge, viel Zeit beim Vorrollen |
| Belastung | 3:00 min | 68–72 | +23..+26 | 22-22 | 2 | 3 min Schlagzahl 22 bei 68–72 % der Schwelle: mittlerer Druck |
| Belastung | 3:00 min | 68–72 | +23..+26 | 26-26 | 2 | 3 min Schlagzahl 26 bei 68–72 % der Schwelle: leichtere Schläge, Watt nicht steigen lassen |
| Ausrudern | 3:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 3 min ganz locker (40–50 % der Schwelle) |

## Kraftausdauer 5 x 5 min, Schlagzahl 18, bei 85-90 % der Schwelle (`watt-kraft-r18-5x5-85-90`)

Fünfmal 5 Minuten bei Schlagzahl 18 mit 85-90 % der Schwellenleistung: wenige, sehr kräftige Schläge. 2 Minuten locker dazwischen.

- **Zweck:** Kraftausdauer knapp unter der Schwelle, hohe Kraft pro Schlag (Puls ca. 80-88 % HFmax, Pulszone 3-4)
- **Niveau / Kategorie:** Fortgeschritten / Schwelle, Tags: moderate, power, threshold, rate-cap, power-based
- **Belegstatus:** angepasst: Krafttraining bei tiefer Schlagzahl (Concept2: 18-22 spm 'fühlt sich wie Krafttraining an'; Wolfson: Power-Einheiten bei r20); Concept2 rät von langen harten Einheiten bei 18-22 ab, deshalb Blöcke à 5 min; Prozentziel eigene Festlegung; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `intervalle-kraft-6x3-r18` liegt bei rund 92-105 % der Schwelle (aus seinen Tempo-Offsets umgerechnet) mit 3-min-Blöcken; `schwelle-30-r20` ist 30 min am Stück bei Schlagzahl 20. Hier längere Blöcke knapp unter der Schwelle bei Schlagzahl 18. Concept2 rät von langen harten Einheiten bei 18-22 ab, deshalb Blöcke à 5 min mit Pause.
- **Quellen:**
  - Concept2: Rowing Stroke Rate Explained (18-22 spm: technique, rhythm, feels like strength work; long hard workouts at this rate not recommended), https://www.concept2.com/news/rowing-stroke-rate-explained (2017-12-01)
  - Wolfson College Boat Club, University of Cambridge: Erging (Wolfson College Boat Club training guide): UT2/UT1/AT/TR/AN by heart rate reserve, endurance at 18-20 spm, sessions 60-90 min in blocks of 20-30 min, https://www.wolfson.cam.ac.uk/sites/default/files/2019-11/wcbc_erging_0.pdf (2019)
  - Concept2: Training with Watts on Your Concept2 Erg (watts rise linearly; 2:30 -> 2:00 and 2:00 -> 1:45 each cost about 100 W; watt-based workouts), https://www.concept2.com/blog/training-with-watts-on-your-concept2-erg (2025-08-21)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–70 | +24..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 70 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 5:00 min | 85–90 | +13..+15 | 17-19 | 4 | 5 min Schlagzahl 18 bei 85–90 % der Schwelle: lange, kräftige Schläge |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 5:00 min | 85–90 | +13..+15 | 17-19 | 4 | 5 min Schlagzahl 18 bei 85–90 % der Schwelle: lange, kräftige Schläge |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 5:00 min | 85–90 | +13..+15 | 17-19 | 4 | 5 min Schlagzahl 18 bei 85–90 % der Schwelle: lange, kräftige Schläge |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 5:00 min | 85–90 | +13..+15 | 17-19 | 4 | 5 min Schlagzahl 18 bei 85–90 % der Schwelle: lange, kräftige Schläge |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 5:00 min | 85–90 | +13..+15 | 17-19 | 4 | 5 min Schlagzahl 18 bei 85–90 % der Schwelle: lange, kräftige Schläge |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Sweet Spot 3 x 8 min bei 88-92 % der Schwelle (`watt-sweetspot-3x8`)

Dreimal 8 Minuten knapp unter der Schwelle (88-92 %), 3 Minuten locker dazwischen. Der Einstieg in die Schwellenarbeit nach einigen Wochen Grundlage.

- **Zweck:** Sweet Spot zwischen UT1 und AT: viel Schwellenreiz bei wenig Ermüdung (Puls ca. 80-88 % HFmax, Pulszone 4)
- **Niveau / Kategorie:** Fortgeschritten (bis 29.11.2026 Einsteiger) / Schwelle, Tags: moderate, threshold, power-based
- **Belegstatus:** angepasst: Sweet-Spot-Konzept aus dem Radsport (88-93 % FTP nach Coggan, Einsteigerform mit kurzen Blöcken; Analogie), aufs Rudern übertragen; keine Ruderquelle für Sweet Spot; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `schwelle-einsteiger-3x5` und `schwelle-2x10` liegen über ihre Tempo-Offsets bei rund 84-92 % der Schwelle. Hier ein enger Zielbereich (88-92 %) und 24 min Belastung als nächster Schritt.
- **Quellen:**
  - BikeRadar: Sweetspot training: the most bang for your training buck? (88-93 % FTP after Coggan; 3 x 10 and 2 x 20 min at 90 % FTP; cycling, secondary source), https://www.bikeradar.com/advice/fitness-and-training/sweet-spot-training-for-cyclists (2023-04-01)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - Concept2: Heart Rate Training with Your Concept2 Erg (5 heart rate zones in % HRmax; hard zones only with medical clearance), https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 45–70 | +24..+47 | 18-22 | 2 | Einrudern 10 min: locker, bis 70 % der Schwelle steigern |
| Belastung | 8:00 min | 88–92 | +12..+14 | 20-24 | 4 | 8 min Sweet Spot bei 88–92 % der Schwelle, gleichmässig |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 8:00 min | 88–92 | +12..+14 | 20-24 | 4 | 8 min Sweet Spot bei 88–92 % der Schwelle, gleichmässig |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 8:00 min | 88–92 | +12..+14 | 20-24 | 4 | 8 min Sweet Spot bei 88–92 % der Schwelle, gleichmässig |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Sweet Spot 3 x 15 min bei 88-94 % der Schwelle (`watt-sweetspot-3x15`)

Dreimal 15 Minuten im Sweet Spot knapp unter der Schwelle, 4 Minuten locker dazwischen: 45 Minuten Schwellenarbeit in einer Einheit.

- **Zweck:** Sweet Spot / unteres AT: Schwellenleistung anheben mit langer Belastungsdauer (Puls ca. 80-88 % HFmax, Pulszone 4)
- **Niveau / Kategorie:** Fortgeschritten / Schwelle, Tags: moderate, threshold, power-based
- **Belegstatus:** angepasst: Sweet Spot aus dem Radsport (88-93 % FTP, 2 x 20 / 3 x 10 min; Analogie); längere Gesamtdauer bei etwas tieferer Intensität nach Seiler et al. 2013 (Radfahrer); Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `schwelle-2x15` entspricht über seine Offsets etwa 88-94 % (30 min Belastung). Hier 45 min Belastung als Ausbaustufe. `grundlage-ut1-3x15` liegt mit rund 74-79 % deutlich tiefer.
- **Quellen:**
  - BikeRadar: Sweetspot training: the most bang for your training buck? (88-93 % FTP after Coggan; 3 x 10 and 2 x 20 min at 90 % FTP; cycling, secondary source), https://www.bikeradar.com/advice/fitness-and-training/sweet-spot-training-for-cyclists (2023-04-01)
  - Wiley: Adaptations to aerobic interval training: interactive effects of exercise intensity and total work duration (Seiler, Jøranson, Olesen, Hetlelid), Scand J Med Sci Sports 23:74-83, doi:10.1111/j.1600-0838.2011.01351.x (4 x 8 min > 4 x 4 and 4 x 16 min), https://doi.org/10.1111/j.1600-0838.2011.01351.x (2013-02)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 45–70 | +24..+47 | 18-22 | 2 | Einrudern 10 min: locker, bis 70 % der Schwelle steigern |
| Belastung | 15:00 min | 88–94 | +11..+14 | 20-24 | 4 | 15 min Sweet Spot bei 88–94 % der Schwelle, gleichmässig |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 15:00 min | 88–94 | +11..+14 | 20-24 | 4 | 15 min Sweet Spot bei 88–94 % der Schwelle, gleichmässig |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 15:00 min | 88–94 | +11..+14 | 20-24 | 4 | 15 min Sweet Spot bei 88–94 % der Schwelle, gleichmässig |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Schwelle 3 x 12 min bei 95-100 % der Schwelle (`watt-schwelle-3x12-95-100`)

Dreimal 12 Minuten genau an der Schwelle (95-100 %), 4 Minuten locker dazwischen.

- **Zweck:** Schwelle / AT: Leistung an der Schwelle verbessern (Puls ca. 85-90 % HFmax, Pulszone 4)
- **Niveau / Kategorie:** Fortgeschritten / Schwelle, Tags: hard, threshold, power-based
- **Belegstatus:** angepasst: Schwellenintervalle 10-15 min mit kurzer Pause (Concept2 3-4 x 6 min; Coggan-Zone 4 90-104 % als Analogie); Prozentbereich am oberen Rand von Zone 4 nach SPEC; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `schwelle-3x10` deckt über Tempo etwa 88-96 % ab. Hier enger und höher (95-100 %), 36 min Belastung.
- **Quellen:**
  - Concept2: Training for a 2K Rowing Ergometer Test - 12 Week Plan (intervals 4x4/5x4 min, 6x3 min, 3-4x6 min; rate 24-34; rest very easy rowing), https://www.concept2.com/training/plans/2k-erg-test-12-week
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - Wiley: Adaptations to aerobic interval training: interactive effects of exercise intensity and total work duration (Seiler, Jøranson, Olesen, Hetlelid), Scand J Med Sci Sports 23:74-83, doi:10.1111/j.1600-0838.2011.01351.x (4 x 8 min > 4 x 4 and 4 x 16 min), https://doi.org/10.1111/j.1600-0838.2011.01351.x (2013-02)
  - Concept2: Heart Rate Training with Your Concept2 Erg (5 heart rate zones in % HRmax; hard zones only with medical clearance), https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 12:00 min | 95–100 | +8..+10 | 22-26 | 4 | 12 min bei 95–100 % der Schwelle, gleichmässig |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 12:00 min | 95–100 | +8..+10 | 22-26 | 4 | 12 min bei 95–100 % der Schwelle, gleichmässig |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 12:00 min | 95–100 | +8..+10 | 22-26 | 4 | 12 min bei 95–100 % der Schwelle, gleichmässig |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Schwellentreppe 2 x 16 min: 90-95-100-105 % der Schwelle (`watt-schwelle-treppe-90-105`)

Zwei Blöcke zu 16 Minuten ohne Pause im Block: alle 4 Minuten 5 % der Schwelle mehr, von 90 bis 105 %. 5 Minuten locker zwischen den Blöcken.

- **Zweck:** Schwelle / AT bis knapp TR: Schwelle von unten nach oben durchlaufen, lernt Leistung präzise zu steigern (Puls ca. 83-92 % HFmax, Pulszone 4-5)
- **Niveau / Kategorie:** Leistung / Schwelle, Tags: hard, threshold, progressive, ladder, power-based
- **Belegstatus:** angepasst: Leistungsstufen mit festen Wattschritten nach Concept2 ('Power Building', +10 W je Minute) auf 5-%-Stufen der Schwelle und 4-min-Stufen übertragen; Zonen nach SPEC 4.1; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `schwelle-4x2000-progressiv` steigert über Tempo und von Stück zu Stück. Hier ohne Pause in festen 5-%-Stufen über die Schwelle hinweg. Das geht nur über Leistung präzise, weil gleiche Prozentschritte bei Tempo unterschiedlich viele Sekunden sind.
- **Quellen:**
  - Concept2: Training with Watts on Your Concept2 Erg (watts rise linearly; 2:30 -> 2:00 and 2:00 -> 1:45 each cost about 100 W; watt-based workouts), https://www.concept2.com/blog/training-with-watts-on-your-concept2-erg (2025-08-21)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - guyru.github.io: Rowing training bands calculator: bands in % of 2k watts after Indoor Sports Services 'Interactive 2000m Programme' (UT2 45-60, UT1 60-70, AT 70-80, TR 80-105, AN 105-115 %); reconstruction, secondary source, https://guyru.github.io/calculators/rowing-training-bands-calculator.html

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 4:00 min | 88–92 | +12..+14 | 20-22 | 4 | 4 min bei 88–92 % der Schwelle |
| Belastung | 4:00 min | 93–97 | +10..+11 | 22-24 | 4 | 4 min bei 93–97 % der Schwelle |
| Belastung | 4:00 min | 98–102 | +7..+9 | 24-26 | 4 | 4 min bei 98–102 % der Schwelle |
| Belastung | 4:00 min | 103–107 | +5..+7 | 26-28 | 5 | 4 min bei 103–107 % der Schwelle |
| Pause (aktiv) | 5:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 5 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 4:00 min | 88–92 | +12..+14 | 20-22 | 4 | 4 min bei 88–92 % der Schwelle |
| Belastung | 4:00 min | 93–97 | +10..+11 | 22-24 | 4 | 4 min bei 93–97 % der Schwelle |
| Belastung | 4:00 min | 98–102 | +7..+9 | 24-26 | 4 | 4 min bei 98–102 % der Schwelle |
| Belastung | 4:00 min | 103–107 | +5..+7 | 26-28 | 5 | 4 min bei 103–107 % der Schwelle |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Over-Under 3 x 2000 m: je 500 m bei 95 und 105 % der Schwelle (`watt-over-under-3x2000m`)

Drei Blöcke zu 2000 m, in denen sich alle 500 m 95 % und 105 % der Schwelle abwechseln. 4 Minuten locker zwischen den Blöcken.

- **Zweck:** Schwelle / AT: Laktat knapp über der Schwelle aufbauen und unter ihr wieder abbauen (Puls ca. 85-90 % HFmax, Pulszone 4)
- **Niveau / Kategorie:** Fortgeschritten / Schwelle, Tags: hard, threshold, over-under, power-based
- **Belegstatus:** angepasst: Over-Under 95/105 % FTP aus dem Radsport (Analogie) auf Distanzabschnitte à 500 m übertragen; keine Ruderquelle für Over-Unders gefunden; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `schwelle-over-under-3x12` wechselt alle 2 min über Zeit. Hier über Distanz (500-m-Abschnitte), was am Monitor leichter zu lesen ist. Die Überphasen haben `hrZone` 4, weil der Puls in 2 min kaum in Zone 5 kommt.
- **Quellen:**
  - TrainerRoad: Over-Under Intervals & Workouts: The Science Behind Them (95 % / 105 % FTP alternating; cycling, secondary source), https://www.trainerroad.com/blog/over-under-intervals-the-science-behind-them-and-tips-for-success/ (2021-11-23)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - Concept2: Heart Rate Training with Your Concept2 Erg (5 heart rate zones in % HRmax; hard zones only with medical clearance), https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 500 m | 93–97 | +10..+11 | 20-22 | 4 | 500 m unter der Schwelle bei 93–97 % |
| Belastung | 500 m | 103–107 | +5..+7 | 24-26 | 4 | 500 m über der Schwelle bei 103–107 % |
| Belastung | 500 m | 93–97 | +10..+11 | 20-22 | 4 | 500 m unter der Schwelle bei 93–97 % |
| Belastung | 500 m | 103–107 | +5..+7 | 24-26 | 4 | 500 m über der Schwelle bei 103–107 % |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 500 m | 93–97 | +10..+11 | 20-22 | 4 | 500 m unter der Schwelle bei 93–97 % |
| Belastung | 500 m | 103–107 | +5..+7 | 24-26 | 4 | 500 m über der Schwelle bei 103–107 % |
| Belastung | 500 m | 93–97 | +10..+11 | 20-22 | 4 | 500 m unter der Schwelle bei 93–97 % |
| Belastung | 500 m | 103–107 | +5..+7 | 24-26 | 4 | 500 m über der Schwelle bei 103–107 % |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 500 m | 93–97 | +10..+11 | 20-22 | 4 | 500 m unter der Schwelle bei 93–97 % |
| Belastung | 500 m | 103–107 | +5..+7 | 24-26 | 4 | 500 m über der Schwelle bei 103–107 % |
| Belastung | 500 m | 93–97 | +10..+11 | 20-22 | 4 | 500 m unter der Schwelle bei 93–97 % |
| Belastung | 500 m | 103–107 | +5..+7 | 24-26 | 4 | 500 m über der Schwelle bei 103–107 % |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## VO2max-Treppe 4 x 4 min: 105-110-115-120 % der Schwelle (`watt-vo2-treppe-105-120`)

Vier Intervalle zu 4 Minuten, jedes 5 % der Schwelle stärker: von 105 bis 120 %. 3 Minuten locker dazwischen.

- **Zweck:** TR / VO2max: maximale Sauerstoffaufnahme, progressiv statt gleichmässig (Puls ca. 88-95 % HFmax, Pulszone 5)
- **Niveau / Kategorie:** Fortgeschritten / Intervalle, Tags: hard, vo2max, progressive, ladder, power-based
- **Belegstatus:** angepasst: 4-min-Intervalle wie Concept2-2k-Plan (4 x 4 min); VO2max-Bereich 105-120 % entspricht Coggan-Zone 5 (Analogie); Stufung in 5-%-Schritten eigene Zusammenstellung; Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `langintervalle-4x4` liegt über seine Offsets bei rund 116-128 % und bleibt gleich. Hier steigt jedes Intervall um 5 %; die erste Stufe ist ein sanfter Einstieg.
- **Quellen:**
  - Concept2: Training for a 2K Rowing Ergometer Test - 12 Week Plan (intervals 4x4/5x4 min, 6x3 min, 3-4x6 min; rate 24-34; rest very easy rowing), https://www.concept2.com/training/plans/2k-erg-test-12-week
  - Springer: Determinants of 2,000 m rowing ergometer performance in elite rowers (Ingham et al.), Eur J Appl Physiol 88:243-246, doi:10.1007/s00421-002-0699-9 (power at VO2max strongest determinant), https://doi.org/10.1007/s00421-002-0699-9 (2002-12)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - Concept2: Heart Rate Training with Your Concept2 Erg (5 heart rate zones in % HRmax; hard zones only with medical clearance), https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 4:00 min | 103–107 | +5..+7 | 24-28 | 5 | 4 min bei 103–107 % der Schwelle |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 4:00 min | 108–112 | +3..+5 | 26-30 | 5 | 4 min bei 108–112 % der Schwelle |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 4:00 min | 113–117 | +2..+3 | 26-30 | 5 | 4 min bei 113–117 % der Schwelle |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 4:00 min | 118–122 | +0..+1 | 28-32 | 5 | 4 min bei 118–122 % der Schwelle |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## 5 x 1200 m bei 105-110 % der Schwelle (`watt-vo2-5x1200m-105-110`)

Fünfmal 1200 m (rund 5 Minuten) knapp über der Schwelle, 3 Minuten locker dazwischen. Gleichmässig rudern, letzte Wiederholung gleich stark wie die erste.

- **Zweck:** TR / VO2max am unteren Rand: viel Zeit nahe der maximalen Sauerstoffaufnahme (Puls ca. 88-93 % HFmax, Pulszone 5)
- **Niveau / Kategorie:** Leistung / Intervalle, Tags: hard, vo2max, power-based
- **Belegstatus:** angepasst: lange VO2max-Intervalle mit etwas tieferer Intensität und grösserer Gesamtdauer (Seiler et al. 2013, Radfahrer; Concept2 4 x 5 min / 3 min); Prozent nach Coggan-Zone 5 (Analogie); Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `intervalle-4x1000-pete` und `intervalle-6x750` laufen etwa im 2k-Tempo (rund 120 % der Schwelle). Hier etwas tiefer und länger, nach der Idee aus Seiler et al. 2013: etwas weniger Intensität und dafür mehr Gesamtdauer.
- **Quellen:**
  - Wiley: Adaptations to aerobic interval training: interactive effects of exercise intensity and total work duration (Seiler, Jøranson, Olesen, Hetlelid), Scand J Med Sci Sports 23:74-83, doi:10.1111/j.1600-0838.2011.01351.x (4 x 8 min > 4 x 4 and 4 x 16 min), https://doi.org/10.1111/j.1600-0838.2011.01351.x (2013-02)
  - Concept2: Training for a 2K Rowing Ergometer Test - 12 Week Plan (intervals 4x4/5x4 min, 6x3 min, 3-4x6 min; rate 24-34; rest very easy rowing), https://www.concept2.com/training/plans/2k-erg-test-12-week
  - Springer: Determinants of 2,000 m rowing ergometer performance in elite rowers (Ingham et al.), Eur J Appl Physiol 88:243-246, doi:10.1007/s00421-002-0699-9 (power at VO2max strongest determinant), https://doi.org/10.1007/s00421-002-0699-9 (2002-12)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 1200 m | 105–110 | +4..+6 | 24-28 | 5 | 1200 m bei 105–110 % der Schwelle, gleichmässig |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 1200 m | 105–110 | +4..+6 | 24-28 | 5 | 1200 m bei 105–110 % der Schwelle, gleichmässig |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 1200 m | 105–110 | +4..+6 | 24-28 | 5 | 1200 m bei 105–110 % der Schwelle, gleichmässig |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 1200 m | 105–110 | +4..+6 | 24-28 | 5 | 1200 m bei 105–110 % der Schwelle, gleichmässig |
| Pause (aktiv) | 3:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 3 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 1200 m | 105–110 | +4..+6 | 24-28 | 5 | 1200 m bei 105–110 % der Schwelle, gleichmässig |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Wechselintervalle 3 x 8 min: 1 min 115-120 %, 1 min 85-90 % der Schwelle (`watt-vo2-wechsel-115-85`)

Drei Blöcke zu 8 Minuten, in denen sich jede Minute 115-120 % und 85-90 % der Schwelle abwechseln. Die ruhigere Minute ist keine Pause. 4 Minuten locker zwischen den Blöcken.

- **Zweck:** TR / VO2max mit wechselnder Leistung: Puls bleibt hoch, mehr Zeit nahe VO2max (Puls ca. 88-95 % HFmax, Pulszone 5)
- **Niveau / Kategorie:** Leistung / Intervalle, Tags: hard, vo2max, threshold, over-under, power-based
- **Belegstatus:** angepasst: Intervalle mit wechselnder Leistung innerhalb der Belastung (Bossi et al. 2020, Radfahrer: mehr Zeit > 90 % VO2max) aufs Rudern übertragen; Prozentwerte eigene Festlegung (Coggan-Zonen 5 und 3/4 als Analogie); Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `intervalle-30-15` hat echte Pausen, `schwelle-over-under-3x12` liegt um die Schwelle. Hier hat die ruhige Minute 85-90 %. Belastungsphasen mit 85-90 % haben `hrZone` 4.
- **Quellen:**
  - Human Kinetics: Optimizing Interval Training Through Power-Output Variation Within the Work Intervals (Bossi, Mesquida, Passfield, Rønnestad, Hopker), IJSPP 15:982-989, doi:10.1123/ijspp.2019-0260 (varied power: more time > 90 % VO2max), https://doi.org/10.1123/ijspp.2019-0260 (2020-04)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - Concept2: Heart Rate Training with Your Concept2 Erg (5 heart rate zones in % HRmax; hard zones only with medical clearance), https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Pause (aktiv) | 4:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 4 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Belastung | 1:00 min | 115–120 | +1..+2 | 28-32 | 5 | 1 min bei 115–120 % der Schwelle |
| Belastung | 1:00 min | 85–90 | +13..+15 | 22-24 | 4 | 1 min bei 85–90 % der Schwelle, nicht locker lassen |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Erster Schritt über die Schwelle: 4 x 3 min bei 100-105 % (`watt-einstieg-4x3-100-105`)

Viermal 3 Minuten knapp über der Schwelle, 2 Minuten locker dazwischen. Kurz und klar, der erste Schritt über die Schwelle nach den ersten Sweet-Spot-Einheiten.

- **Zweck:** AT bis TR: erste harte Intervalle mit sicherem Ziel, weil das Prozent an die eigene Schwelle gebunden ist (Puls ca. 85-92 % HFmax, Pulszone 4-5)
- **Niveau / Kategorie:** Fortgeschritten (bis 29.11.2026 Einsteiger) / Intervalle, Tags: hard, threshold, vo2max, power-based. Einrudern seit 29.11.2026 10 min, Ausrudern 5 min.
- **Belegstatus:** angepasst: kurze Intervalle mit 2 min Pause nach Concept2-2k-Plan (6 x 3 min / 2 min), für Einsteiger gekürzt; Prozent an der Grenze Coggan-Zone 4/5 (Analogie); Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `intervalle-einsteiger-6x1` hat kurze Stücke im 2k-Tempo, `intervalle-6x3` rund 111-119 % für Fortgeschrittene. Hier ein kurzer Einstieg knapp über der Schwelle. Die Arbeitsphasen haben `hrZone` 4, weil der Puls in 3 min erst gegen Ende in Zone 5 steigt.
- **Quellen:**
  - Concept2: Training for a 2K Rowing Ergometer Test - 12 Week Plan (intervals 4x4/5x4 min, 6x3 min, 3-4x6 min; rate 24-34; rest very easy rowing), https://www.concept2.com/training/plans/2k-erg-test-12-week
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/
  - Concept2: Heart Rate Training with Your Concept2 Erg (5 heart rate zones in % HRmax; hard zones only with medical clearance), https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 3:00 min | 100–105 | +6..+8 | 22-26 | 4 | 3 min bei 100–105 % der Schwelle, gleichmässig |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 3:00 min | 100–105 | +6..+8 | 22-26 | 4 | 3 min bei 100–105 % der Schwelle, gleichmässig |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 3:00 min | 100–105 | +6..+8 | 22-26 | 4 | 3 min bei 100–105 % der Schwelle, gleichmässig |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 3:00 min | 100–105 | +6..+8 | 22-26 | 4 | 3 min bei 100–105 % der Schwelle, gleichmässig |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Gleiche Leistung, andere Schlagzahl: 4 x 6 min bei 90-95 % der Schwelle (`watt-tempo-erhalt-schwelle-4x6`)

Vier Blöcke zu 6 Minuten an der Schwelle: je 2 Minuten bei Schlagzahl 20, 24 und 28, die Leistung bleibt gleich. 2 Minuten locker zwischen den Blöcken.

- **Zweck:** Schwelle / AT und Rhythmus: Druck pro Schlag bei hoher Leistung steuern, eigene effizienteste Schlagzahl finden (Puls ca. 83-90 % HFmax, Pulszone 4)
- **Niveau / Kategorie:** Leistung / Technik & Rhythmus, Tags: hard, threshold, technique, rate-ladder, power-based
- **Belegstatus:** angepasst: Schlagzahlbereiche nach Concept2; gleiche Leistung bei wechselnder Schlagzahl als eigene Übungsform, Gegenstück zu Frequenzstufen mit steigendem Tempo; Puls und Sauerstoffaufnahme hängen auch von der Schlagzahl ab (Nakamura 1989, nur Abstract); Tempo-Rückfall (paceOffset*) abgeleitet aus powerPct* für Referenzsplit 2:00 (2k 8:00 -> T = 166,1 W, Watt = 2,80/(Tempo/500)^3)
- Abgrenzung: `schwelle-frequenzstufen-3x9` wird mit jeder Schlagzahl schneller. Hier ist es umgekehrt: Die Leistung bleibt an der Schwelle, nur die Schlagzahl wechselt. Das Gegenstück für Einsteiger in der Grundlage ist `watt-tempowechsel-gleiche-leistung`.
- **Quellen:**
  - Concept2: Rowing Stroke Rate Explained (18-22 spm: technique, rhythm, feels like strength work; long hard workouts at this rate not recommended), https://www.concept2.com/news/rowing-stroke-rate-explained (2017-12-01)
  - Concept2: Training with Watts on Your Concept2 Erg (watts rise linearly; 2:30 -> 2:00 and 2:00 -> 1:45 each cost about 100 W; watt-based workouts), https://www.concept2.com/blog/training-with-watts-on-your-concept2-erg (2025-08-21)
  - Japanese Society of Physical Fitness and Sports Medicine: Determinants of exercise intensity using a rowing ergometer (Nakamura, Tamaki, Tomita, Muraoka), Jpn J Phys Fitness Sports Med 38:55-63, doi:10.7600/jspfsm1949.38.55 (oxygen uptake rises with stroke rate; abstract), https://doi.org/10.7600/jspfsm1949.38.55 (1989)
  - TrainingPeaks: Joe Friel's Quick Guide to Setting Zones (Allen & Coggan power zones in % FTP: <55, 55-74, 75-89, 90-104, 105-120; cycling, used as analogy), https://www.trainingpeaks.com/learn/articles/joe-friel-s-quick-guide-to-setting-zones/

| Phase | Umfang | % Schwelle | Tempo-Rückfall (2k + s) | Schlagzahl | Pulszone | Label |
|---|---|---|---|---|---|---|
| Einrudern | 10:00 min | 50–75 | +21..+42 | 18-24 | 2 | Einrudern 10 min: locker beginnen, bis 75 % der Schwelle steigern, am Ende 3 kurze Antritte |
| Belastung | 2:00 min | 90–95 | +10..+13 | 20-20 | 4 | 2 min Schlagzahl 20 bei 90–95 % der Schwelle, kräftig |
| Belastung | 2:00 min | 90–95 | +10..+13 | 24-24 | 4 | 2 min Schlagzahl 24 bei 90–95 % der Schwelle, mittel |
| Belastung | 2:00 min | 90–95 | +10..+13 | 28-28 | 4 | 2 min Schlagzahl 28 bei 90–95 % der Schwelle, leichter, schneller Rhythmus |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 2:00 min | 90–95 | +10..+13 | 20-20 | 4 | 2 min Schlagzahl 20 bei 90–95 % der Schwelle, kräftig |
| Belastung | 2:00 min | 90–95 | +10..+13 | 24-24 | 4 | 2 min Schlagzahl 24 bei 90–95 % der Schwelle, mittel |
| Belastung | 2:00 min | 90–95 | +10..+13 | 28-28 | 4 | 2 min Schlagzahl 28 bei 90–95 % der Schwelle, leichter, schneller Rhythmus |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 2:00 min | 90–95 | +10..+13 | 20-20 | 4 | 2 min Schlagzahl 20 bei 90–95 % der Schwelle, kräftig |
| Belastung | 2:00 min | 90–95 | +10..+13 | 24-24 | 4 | 2 min Schlagzahl 24 bei 90–95 % der Schwelle, mittel |
| Belastung | 2:00 min | 90–95 | +10..+13 | 28-28 | 4 | 2 min Schlagzahl 28 bei 90–95 % der Schwelle, leichter, schneller Rhythmus |
| Pause (aktiv) | 2:00 min | 45–55 | +36..+47 | 16-20 | 1 | Pause 2 min: locker weiterrudern (45–55 % der Schwelle) |
| Belastung | 2:00 min | 90–95 | +10..+13 | 20-20 | 4 | 2 min Schlagzahl 20 bei 90–95 % der Schwelle, kräftig |
| Belastung | 2:00 min | 90–95 | +10..+13 | 24-24 | 4 | 2 min Schlagzahl 24 bei 90–95 % der Schwelle, mittel |
| Belastung | 2:00 min | 90–95 | +10..+13 | 28-28 | 4 | 2 min Schlagzahl 28 bei 90–95 % der Schwelle, leichter, schneller Rhythmus |
| Ausrudern | 5:00 min | 40–50 | +42..+54 | 16-20 | 1 | Ausrudern 5 min ganz locker (40–50 % der Schwelle) |

## Sportmedizinische Prüfung (29.11.2026)

Alle 15 Programme geprüft auf Belastung je Niveau, Pausen bei Intervallen über der Schwelle, Gesamtzeit in Zone 4/5, Einrudern vor harten Teilen und Risiken für Untrainierte und Masters. Massstäbe und Belege wie in `puls.md`, Abschnitt „Sportmedizinische Prüfung (29.11.2026)": ACSM 2011 (Garber et al.), ACSM-Screening 2015 (Riebe et al.), ACSM Ältere 2009 (Chodzko-Zajko et al.), Seiler et al. 2013; zusätzlich Buchheit & Laursen 2013 (Fundus study:1047: wirksame HIT-Einheiten haben mehrere Minuten über 90 % VO2max, Pause als eigene Stellgrösse) und die Pausen des Concept2-2k-Plans (Fundus practice:983: 4 x 4 min / 2-3 min, 6 x 3 min / 2 min). Zonen: SPEC 4.1 (Zone 4 = 88-102 %, Zone 5 > 102 % der Schwelle).

**Ergebnis**
- Einsteiger dürfen nach der Faustregel in Zone 1-2 (wenig Zone 3) trainieren. `watt-sweetspot-3x8` (88-92 %) liegt vollständig in Zone 4, `watt-einstieg-4x3-100-105` (100-105 %) an der Grenze Zone 4/5. **Beide gehören zu Fortgeschritten.** Dazu kommt: Einsteiger haben oft noch keine gemessene Schwelle (Altwert aus 2k 8:00 hat laut SPEC 2.2 eine Unsicherheit von 15 %); ein Prozentziel um 100 % kann dann real 115 % sein.
- Pausen bei Intervallen über der Schwelle: `watt-vo2-treppe-105-120` 3 min auf 4 min (75 %), `watt-vo2-5x1200m-105-110` 3 min auf ca. 5 min (60 %), `watt-vo2-wechsel-115-85` 4 min auf 8-min-Blöcke (50 %, die ruhigen Minuten im Block liegen bei 85-90 %), `watt-einstieg-4x3-100-105` 2 min auf 3 min (67 %), `watt-over-under-3x2000m` 4 min auf ca. 8 min (50 %). Alle erfüllen die Faustregel (≥ 50 % der Belastung).
- Gesamtzeit in Zone 4/5: 24-45 min (Sweet Spot 3 x 15 = 45 min bei 88-94 %, unter der Schwelle; 3 x 12 bei 95-100 % = 36 min). Das passt zu Seiler et al. 2013 (32 min Belastung bei ca. 90 % HFpeak wirksamer als 16 min bei ca. 94 %); die 45-min-Einheit bleibt Fortgeschritten, weil sie unter der Schwelle liegt.
- Einrudern vor Zone 4/5 überall 10 min (nach der Änderung auch beim 4 x 3 min), Ausrudern überall 5 min, ausser den beiden leichten Einsteiger-Programmen (3-5 min, Zone 1-2: ausreichend).

**Änderungen**

| Programm | Änderung | Grund |
|---|---|---|
| `watt-sweetspot-3x8` | Niveau Einsteiger → **Fortgeschritten**, Tag `beginner-friendly` entfernt, Summary: „Einstieg in die Schwellenarbeit nach einigen Wochen Grundlage" | 88-92 % = Zone 4; 24 min Zone 4 sind für Untrainierte intensiv (ACSM: intensive Belastung erst nach Gewöhnung). Als erste Schwellen-Einheit für Fortgeschrittene ideal. |
| `watt-einstieg-4x3-100-105` | Niveau Einsteiger → **Fortgeschritten**; Name „Erster Schritt über die Schwelle: 4 x 3 min bei 100-105 %"; Einrudern 5 → 10 min (50-75 %, 3 Antritte, wie die anderen Schwellenprogramme); Ausrudern 3 → 5 min; Tags `beginner-friendly` und `time-efficient` entfernt (jetzt 33 min); Summary und Zweck angepasst | Über 100 % der Schwelle nur für Fortgeschrittene; vor Belastung um die Schwelle ≥ 10 min Einrudern. Die id bleibt, damit nichts bricht. |
| `watt-kraft-r18-5x5-85-90` | Summary: bei Rückenbeschwerden lieber Schlagzahl 20-22 | Sehr kräftige Schläge bei 18 spm belasten den Rücken; vor allem für Masters. |

**Geprüft und unverändert**: `watt-vo2-treppe-105-120` bleibt Fortgeschritten (wie `langintervalle-4x4` im Bestand, aber mit längerer Pause); die letzte Stufe 120 % entspricht etwa 89 % der 4-min-Maximalleistung (Faktor 0,739 aus SPEC 2.1) und ist sehr hart, die Pause von 3 min reicht. `watt-schwelle-treppe-90-105`, `watt-vo2-5x1200m-105-110`, `watt-vo2-wechsel-115-85`, `watt-tempo-erhalt-schwelle-4x6` bleiben Leistung. Die Einsteiger-Programme `watt-stufen-60-75` (bis 77 %) und `watt-tempowechsel-gleiche-leistung` (68-72 %) passen.

