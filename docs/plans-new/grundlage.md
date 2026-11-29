# Neue Programme, Familie Grundlage (Grundlage, Langdistanz, Technik & Rhythmus, Regeneration)

Stand 26.11.2026 (27.11.2026: `grundlage-locker-15` für den Wiedereinstieg nachgetragen). 26 neue Programme für RowCoach. Erzeugt mit einem Python-Skript (Phasen ausgerollt, Prüfungen auf Format, Tags, Ein-/Ausrudern, `time-efficient` ≤ 30 min).

## Methode

- Recherche-Reihenfolge Zotero → Fundus → Web. **Zotero (`zrag`)**: Der Zotero-Server war während der Sitzung meist nicht erreichbar (Verbindung abgewiesen bzw. abgebrochene Antworten); die eine erfolgreiche Suche ("polarized training") lieferte nur zwei unbenannte Transkript-Notizen ohne Bezug. Kein Zotero-Beleg verwendet. **Fundus** (Projekt `rowcoach`): vorhanden waren die Einträge der ersten Recherche (Wolfson-Zonen, Seiler & Tønnessen, Concept2 2k-Plan, Couch to Consistency, Gluckman); sie wurden übernommen. **Web**: Concept2 (Halbmarathon- und Marathon-Plan, Pulszonen-Blog, Low Stroke Rates, Stroke Rate Explained, Rowing Drills, Foot Straps, Art of Recovery, 8 Classic Running Workouts, Couch to Consistency), Pete Plan (Blog), row2k, Breaking Muscle.
- **Tempo** (Sekunden pro 500 m relativ zum 2000-m-Tempo, Bezug ca. 2:00/500 m): Die Concept2-Pläne für Halbmarathon und Marathon geben die Bänder relativ zum 5000-m-Tempo an: UT2 = 5k +18..22 s, UT1 = 5k +14..18 s, Halbmarathon-Tempo = 5k +8..12 s, Marathon-Tempo = 5k +10..14 s, Schwelle = 5k +6..10 s. Umrechnung mit 5k = 2k + 7..8 s (Faster Masters, Sekundärquelle, wie in der ersten Recherche) ergibt (gerundet): **UT2 2k +25..30**, **UT1 2k +21..26**, **HM-Tempo 2k +15..20**, **Marathon-Tempo 2k +17..22**. Das ist "abgeleitet". Die bestehenden Programme nutzen für UT2 +26..31 (aus Wolfson, 50-55 % der 2k-Leistung); beide Ableitungen stimmen bis auf 1 s überein.
- **Pete Plan Steady**: mind. 22, höchstens 25 spm, mindestens 10 s/500 m langsamer als die Ausdauerintervalle (die etwa im 5k-Tempo liegen) → 2k +18..24 (abgeleitet). Die oft genannte Faustregel "2k +18..22 s" fand ich nur in einer Suchzusammenfassung, nicht im Forumstext; nicht verwendet.
- **Regeneration**: Concept2 "Art of Recovery": 10-20 min, Start 40+ s langsamer als 2k-Tempo, langsam Richtung 20-30 s langsamer → hier 2k +32..50 (Zone 1).
- **Drills** (Pausen, Pick, Feet out, wenigste Schläge) haben bewusst keine Tempovorgabe, weil verkürzte Schläge die Pace verfälschen; die Anweisung steht im Label.

## Pulszonen

`hrZone` nach dem Concept2-Blog "Heart Rate Training with Your Concept2 Erg" (2025): Zone 1 = 50-60 % HFmax (Erholung, Technik, Drills), Zone 2 = 60-70 % (Ausdauer/Steady state, "über 30 Minuten haltbar"), Zone 3 = 70-80 % (aerob/Tempo), Zone 4 = 80-90 % (anaerobe Schwelle), Zone 5 = 90-100 % (VO2max). Die Zonennummern entsprechen denen im BRIEF; die Prozentgrenzen im Concept2-Blog liegen 5 Punkte tiefer als die BRIEF-Grenzen (dort Zone 2 = 65-75 %). In den `purpose`-Texten stehen die Concept2-Werte, wie bei den bestehenden 10 Programmen (UT2 60-70 %). Die Concept2-Halbmarathon-/Marathonpläne nennen dieselben Werte (UT2 60-70 %, UT1 70-80 %, HM/MP 75-85 %).

## Nicht abrufbar / Lücken

- GB Rowing Team Training Matrix und British-Rowing-Plus-Artikel (Weiterleitung auf die Startseite), daher keine offiziellen britischen Bandwerte (wie in der ersten Recherche).
- Faster Masters Rowing (Wartungsseite); die 5k-Umrechnung stammt aus der ersten Recherche.
- Wolverine Plan (Mike Caviston): kein vollständiges Originaldokument gefunden; nur Forenzitate (Level 3 ca. 2k +15, Level 4 über Ref Pace, Level-3-Einheiten bis über eine Stunde). Deshalb kein eigenes Wolverine-Programm.
- Concept2 UK Marathon-Seite (403). Concept2-Drill-Seite gibt keine Schlagzahlen und Dauern; die Blocklängen der Drills sind eigene Festlegung.
- Concept2 Couch to Consistency nennt für "30 min, Schlagzahl wechselnd 22/26" keine Intervalllänge; 2 min ist eigene Festlegung.


## Lockere Grundlage 15 Minuten (`grundlage-locker-15`)

- Erklärung: 10 Minuten gleichmässig im Gesprächstempo bei niedriger Schlagzahl, mit kurzem Ein- und Ausrudern – für den Wiedereinstieg oder einen knappen Tag.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, time-efficient
- Belegstatus: angepasst: wie `grundlage-ut2-20` und `grundlage-locker-30` (Concept2 Zone 2, 60-70 % HFmax; Wolfson UT2 18-20 spm); Dauer 15 min als Kurzform für den sanften Wiedereinstieg gewählt (`ReentryRule.shortPlans`, erste Wahl). Pace-Offset wie `grundlage-locker-30` (2k +26..31), abgeleitet aus Wolfson bzw. Concept2-Tabelle und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source
- Geschätzte Dauer: ca. 15 min (nachgetragen 27.11.2026)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 3:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd |
| work | 10:00 min | 18-20 | 2 | 2k +26..+31 s/500 m | - | Grundlage UT2 10 min, Gesprächstempo, Schlagzahl 18-20 |
| cooldown | 2:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Kurze Grundlage 20 Minuten (`grundlage-ut2-20`)

- Erklärung: 20 Minuten gleichmässig im Gesprächstempo bei Schlagzahl 18-22, mit kurzem Ein- und Ausrudern.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, time-efficient
- Belegstatus: angepasst: Concept2 Zone 2 (60-70 % HFmax, 'über 30 Minuten haltbar'), Wolfson UT2 18-20 spm; Dauer 20 min als Kurzform gewählt. Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source
- Geschätzte Dauer: ca. 28 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 4:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 20:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Grundlage UT2 20 min, Gesprächstempo, Schlagzahl 18-22 |
| cooldown | 4:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Grundlage 3 x 20 Minuten, Schlagzahl 20 (`grundlage-3x20-r20`)

- Erklärung: Drei Blöcke zu 20 Minuten bei Schlagzahl 20 im UT2 mit je 45 Sekunden Pause zum Trinken.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic, rate-cap
- Belegstatus: direkt: Wolfson nennt 3 x 20 min r20 mit 45 s Pause als typische UT2-Einheit; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 1 and p. 11
- Geschätzte Dauer: ca. 72 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 20:00 min | 19-21 | 2 | 2k +25..+30 s/500 m | - | Block UT2 bei Schlagzahl 20 (1/3) |
| rest | 0:45 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 20:00 min | 19-21 | 2 | 2k +25..+30 s/500 m | - | Block UT2 bei Schlagzahl 20 (2/3) |
| rest | 0:45 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 20:00 min | 19-21 | 2 | 2k +25..+30 s/500 m | - | Block UT2 bei Schlagzahl 20 (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Grundlage 2 x 30 Minuten, Schlagzahl 18 (`grundlage-2x30-r18`)

- Erklärung: Zwei lange Blöcke zu 30 Minuten bei Schlagzahl 18: lange, kräftige Schläge bei ruhigem Puls.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic, rate-cap
- Belegstatus: direkt: Wolfson nennt 2 x 30 min r18 (UT2, Blöcke von 20-30 min); Pause 1 min aktiv eigene Annahme; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters). Concept2 warnt vor langen harten Einheiten bei 18-22 spm, deshalb strikt locker.
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Rowing Stroke Rate Explained
- Geschätzte Dauer: ca. 71 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 30:00 min | 17-19 | 2 | 2k +25..+30 s/500 m | - | Block UT2 bei Schlagzahl 18 (1/2): lange Schläge, nicht hart ziehen |
| rest | 1:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern |
| work | 30:00 min | 17-19 | 2 | 2k +25..+30 s/500 m | - | Block UT2 bei Schlagzahl 18 (2/2): lange Schläge, nicht hart ziehen |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Lange Grundlage 90 Minuten (3 x 30) (`langdistanz-ut2-90`)

- Erklärung: 90 Minuten UT2 in drei Blöcken zu 30 Minuten bei Schlagzahl 18-20, kurze Trinkpausen dazwischen.
- Zweck/Bereich: Lange aerobe Grundlage, Fettstoffwechsel, Kapillarisierung (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: easy, aerobic
- Belegstatus: angepasst: Wolfson (Ausdauereinheiten 60-90 min in Blöcken von 20-30 min, 18-20 spm); Seiler & Tønnessen: extensive Einheiten 60-120 min dominieren bei Elite-Ruderern; Pausen 1 min eigene Annahme; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 1 and p. 11; Concept2 - Heart Rate Training with Your Concept2 Erg; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 105 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (1/3) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (2/3) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Grundlage 5000 m (`grundlage-5000m-ut2`)

- Erklärung: 5000 m in gleichmässigem Gesprächstempo; der Klassiker für den Einstieg in längere Strecken.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly
- Belegstatus: direkt: Concept2 ('5k row at a pace where you can maintain a conversation', 24-26 spm); Beginner Pete Plan startet mit 2 x 5000 m pro Woche. Schlagzahl 20-24 als Mittelweg zwischen Concept2 (24-26) und UT2 (18-20); Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - 8 Classic Running Workouts to Row (5k conversational 24-26 spm; long row; rest and recovery 30-45 min or 4 x 1500 m / 3 min); The Pete Plan (thepeteplan.wordpress.com) - Beginner Training (Beginner Pete Plan: 2 x 5000 m steady per week, +500 m per week); training blog, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 35 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 5000 m | 20-24 | 2 | 2k +25..+30 s/500 m | - | 5000 m im Gesprächstempo, gleichmässig, Schlagzahl 20-24 |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Steady 8000 m, Schlagzahl 22-25 (Pete Plan) (`grundlage-8000m-steady-r22`)

- Erklärung: 8000 m Steady-Distanz nach dem Pete Plan: Schlagzahl 22-25, deutlich langsamer als Intervalltempo, so dass man am nächsten Tag wieder hart trainieren kann.
- Zweck/Bereich: UT2 bis unteres UT1 (Puls ca. 65-75 % HFmax, Pulszone 2-3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic
- Belegstatus: direkt: Pete Plan (Steady-Distanz ca. 8-15 km, mind. 22, höchstens 25 spm, 'if in doubt, go slower'); Pace abgeleitet: mind. 10 s langsamer als Ausdauerintervalle (ca. 5k-Tempo) -> 2k +18..24 s
- Quellen: The Pete Plan (thepeteplan.wordpress.com) - The Pete Plan (steady distance ~8-15k, min. 22 spm, max. 25 spm, at least 10 s/500 m slower than endurance intervals); training blog, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 48 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 8000 m | 22-25 | 2 | 2k +18..+24 s/500 m | - | 8000 m steady, Schlagzahl 22-25, im Zweifel langsamer |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Grundlage 10 000 m (`grundlage-10000m-ut2`)

- Erklärung: 10 km ruhig im UT2 bei Schlagzahl 18-22; die Standard-Langeinheit im Halbmarathon-Plan von Concept2.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic, c2-ranked
- Belegstatus: direkt: Concept2 Halbmarathon-Plan (Session 3: 10 km UT2, Wochen 1-6); Schlagzahl aus Wolfson (UT2 18-20) leicht erweitert; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 59 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 10000 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | 10 000 m UT2, Schlagzahl 18-22, gleichmässig |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## UT1 3 x 15 Minuten (`grundlage-ut1-3x15`)

- Erklärung: Drei Blöcke zu 15 Minuten im UT1, etwas zügiger als Gesprächstempo, mit 3 Minuten lockerer Pause.
- Zweck/Bereich: UT1 / obere Grundlage (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic
- Belegstatus: direkt: Concept2 Halbmarathon-Plan Woche 3 (3 x 15 min UT1, Pausen höchstens 3 min); Schlagzahl 20-24 aus Wolfson-Bändern eingegrenzt; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg; Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source
- Geschätzte Dauer: ca. 62 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 15:00 min | 20-24 | 3 | 2k +21..+26 s/500 m | - | Block UT1 15 min, Schlagzahl 20-24 (1/3) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern |
| work | 15:00 min | 20-24 | 3 | 2k +21..+26 s/500 m | - | Block UT1 15 min, Schlagzahl 20-24 (2/3) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern |
| work | 15:00 min | 20-24 | 3 | 2k +21..+26 s/500 m | - | Block UT1 15 min, Schlagzahl 20-24 (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Halbmarathon 21 097 m ruhig (`langdistanz-halbmarathon`)

- Erklärung: Halbmarathon in ruhigem, gleichmässigem Tempo (UT2 bis unteres UT1), unterteilt in drei Abschnitte mit Trinkhinweis.
- Zweck/Bereich: Lange aerobe Ausdauer (Puls ca. 65-75 % HFmax, Pulszone 2-3)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: moderate, aerobic, c2-ranked
- Belegstatus: angepasst: Concept2 Halbmarathon-Plan (lange Fahrten 'slow and controlled', unterwegs essen und trinken), Concept2 Rangliste Halbmarathon; Tempo zwischen UT2 und UT1 gewählt (kein Wettkampftempo); Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Concept2 - 8 Classic Running Workouts to Row (5k conversational 24-26 spm; long row; rest and recovery 30-45 min or 4 x 1500 m / 3 min); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 115 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 7000 m | 20-22 | 2 | 2k +23..+28 s/500 m | - | Halbmarathon Abschnitt 1/3 (7000 m): ruhig anfangen, Schlagzahl 20-22 |
| work | 7000 m | 20-22 | 2 | 2k +23..+28 s/500 m | - | Halbmarathon Abschnitt 2/3 (7000 m): beim Wechsel trinken, Tempo halten |
| work | 7097 m | 20-24 | 3 | 2k +22..+27 s/500 m | - | Halbmarathon Abschnitt 3/3 (7097 m): trinken, dann gleichmässig ins Ziel |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Marathon 42 195 m ruhig (`langdistanz-marathon`)

- Erklärung: Marathon im UT2-Tempo, in vier Abschnitte geteilt; bei jedem Wechsel trinken und etwas essen. Nur mit Vorbereitung (lange Fahrten bis 30 km).
- Zweck/Bereich: Sehr lange aerobe Ausdauer (Puls ca. 60-75 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: moderate, aerobic, c2-ranked
- Belegstatus: angepasst: Concept2 Marathon-Plan (lange UT2-Fahrten bis 34 km, 'fuel and hydrate during rows longer than 90 minutes', 'slow and controlled'); hier im UT2-Tempo statt Marathon-Renntempo; Abschnitte 10/10/10/12,195 km eigene Gliederung; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Concept2 - 8 Classic Running Workouts to Row (5k conversational 24-26 spm; long row; rest and recovery 30-45 min or 4 x 1500 m / 3 min); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 220 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 10000 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | Marathon Abschnitt 1/4 (10 000 m): UT2, Schlagzahl 18-22, ganz ruhig anfangen |
| work | 10000 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | Marathon Abschnitt 2/4 (10 000 m): UT2, Schlagzahl 18-22, vorher trinken und essen |
| work | 10000 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | Marathon Abschnitt 3/4 (10 000 m): UT2, Schlagzahl 18-22, vorher trinken und essen |
| work | 12195 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | Marathon Abschnitt 4/4 (12 195 m): trinken, Technik sauber halten, gleichmässig ins Ziel |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## 60 Minuten am Stück (`langdistanz-60min`)

- Erklärung: Eine Stunde ohne Pause im oberen Grundlagenbereich; als Concept2-Ranglistenstrecke auch zum Vergleichen.
- Zweck/Bereich: UT1 / obere Grundlage (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Langdistanz · Tags: moderate, aerobic, c2-ranked
- Belegstatus: angepasst: Wolfson (Ausdauereinheiten 60-90 min), Concept2 Rangliste 60 min, Concept2 'longer rows require a lower stroke rate'; Schlagzahl 20-24 und UT1-Tempo eigene Zuordnung; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Rowing Stroke Rate Explained
- Geschätzte Dauer: ca. 71 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 20:00 min | 20-22 | 2 | 2k +23..+28 s/500 m | - | 60 min (1/3, 0-20 min): ruhig anfangen, UT2 bis UT1 |
| work | 20:00 min | 20-24 | 3 | 2k +21..+26 s/500 m | - | 60 min (2/3, 20-40 min): Tempo halten, UT1 |
| work | 20:00 min | 20-24 | 3 | 2k +20..+25 s/500 m | - | 60 min (3/3, 40-60 min): gleich oder leicht schneller |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Halbmarathon-Tempo 2 x 20 Minuten (`langdistanz-hmp-2x20`)

- Erklärung: Zwei Blöcke zu 20 Minuten im angestrebten Halbmarathon-Tempo mit 3 Minuten lockerer Pause.
- Zweck/Bereich: Halbmarathon-Renntempo, obere Grundlage bis knapp unter Schwelle (Puls ca. 75-85 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Langdistanz · Tags: moderate, aerobic, race-pace
- Belegstatus: direkt: Concept2 Halbmarathon-Plan Wochen 7 und 9 (2 x 20 min HMP, HMP = 5k +8..12 s, 75-85 % HFmax, Pause höchstens 3 min); Schlagzahl 22-26 eigene Eingrenzung; Pace-Offset abgeleitet mit 5k = 2k + 7-8 s
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 57 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 20:00 min | 22-26 | 3 | 2k +15..+20 s/500 m | - | Block 20 min im Halbmarathon-Tempo, Schlagzahl 22-26 (1/2) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern |
| work | 20:00 min | 22-26 | 3 | 2k +15..+20 s/500 m | - | Block 20 min im Halbmarathon-Tempo, Schlagzahl 22-26 (2/2) |
| cooldown | 6:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Marathon-Tempo 3 x 25 Minuten (`langdistanz-mp-3x25`)

- Erklärung: Drei Blöcke zu 25 Minuten im angestrebten Marathon-Tempo mit 3 Minuten lockerer Pause; Generalprobe für Tempo und Verpflegung.
- Zweck/Bereich: Marathon-Renntempo, obere Grundlage (Puls ca. 75-85 % HFmax, Pulszone 3)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: moderate, aerobic, race-pace
- Belegstatus: direkt: Concept2 Marathon-Plan Woche 10 (3 x 25 min MP, MP = 5k +10..14 s, 75-85 % HFmax); Pausenlänge 3 min angelehnt an Halbmarathon-Plan; Schlagzahl 20-24 eigene Eingrenzung; Pace-Offset abgeleitet mit 5k = 2k + 7-8 s
- Quellen: Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 94 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 25:00 min | 20-24 | 3 | 2k +17..+22 s/500 m | - | Block 25 min im Marathon-Tempo, Schlagzahl 20-24 (1/3) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern, trinken |
| work | 25:00 min | 20-24 | 3 | 2k +17..+22 s/500 m | - | Block 25 min im Marathon-Tempo, Schlagzahl 20-24 (2/3) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern, trinken |
| work | 25:00 min | 20-24 | 3 | 2k +17..+22 s/500 m | - | Block 25 min im Marathon-Tempo, Schlagzahl 20-24 (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Grundlage mit Schlagzahl-Deckel 18, 30 Minuten (`grundlage-rate-cap-r18`)

- Erklärung: 30 Minuten UT2 mit höchstens 18 Schlägen pro Minute: das Tempo kommt aus langen, verbundenen Schlägen, nicht aus der Frequenz.
- Zweck/Bereich: UT2 mit Frequenzbegrenzung, Länge und Rhythmus (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, rate-cap
- Belegstatus: angepasst: Wolfson (UT2 18-20 spm), Concept2 'Low Stroke Rates' (niedrige Frequenz unter ca. 22 spm für Kontrolle des Rollwegs); Concept2 warnt vor langen harten Einheiten bei 18-22 spm, daher locker; Deckel 18 und Dauer eigene Wahl; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Rowing Stroke Rate Explained; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 40 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 30:00 min | 16-18 | 2 | 2k +28..+33 s/500 m | - | UT2 30 min, Schlagzahl höchstens 18: lang und verbunden, nicht hart ziehen |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Progressive Grundlage 40 Minuten (`grundlage-progressiv-4x10`)

- Erklärung: 40 Minuten ohne Pause, alle 10 Minuten etwa 3 Sekunden pro 500 m schneller: von UT2 bis UT1.
- Zweck/Bereich: Aerobe Grundlage mit Steigerung (Puls ca. 60-80 % HFmax, Pulszone 2-3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, progressive, negative-split
- Belegstatus: abgeleitet: Stufen von UT2 bis UT1 nach Concept2-Tempotabelle (UT2 = 5k +18..22, UT1 = 5k +14..18); Aufbau als Progression ist eigene Zusammenstellung (kein direkter Beleg für genau dieses Format)
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 50 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 10:00 min | 18-20 | 2 | 2k +29..+33 s/500 m | - | Stufe 1/4 (10 min): ganz ruhig, Schlagzahl 18-20 |
| work | 10:00 min | 18-20 | 2 | 2k +26..+30 s/500 m | - | Stufe 2/4 (10 min): etwas zügiger, Schlagzahl 18-20 |
| work | 10:00 min | 20-22 | 3 | 2k +23..+27 s/500 m | - | Stufe 3/4 (10 min): zügiger, Übergang UT1, Schlagzahl 20-22 |
| work | 10:00 min | 20-24 | 3 | 2k +20..+24 s/500 m | - | Stufe 4/4 (10 min): UT1, kontrolliert, Schlagzahl 20-24 |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Frequenzwechsel 22/26, 30 Minuten (`grundlage-frequenzwechsel-22-26`)

- Erklärung: 30 Minuten durchgehend, alle 2 Minuten Wechsel zwischen Schlagzahl 22 und 26; lockerer Fahrtspiel-Charakter.
- Zweck/Bereich: Aerobe Grundlage mit Frequenzwechsel (Puls ca. 60-80 % HFmax, Pulszone 2-3)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: moderate, aerobic, fartlek, beginner-friendly
- Belegstatus: direkt: Concept2 Couch to Consistency Woche 2 Tag 4 (30 min, Schlagzahl wechselnd 22/26); Wechsel alle 2 min ist eigene Festlegung (Plan nennt keine Intervalllänge); Pace-Offset abgeleitet
- Quellen: Concept2 - Beginner's Training Plan for Concept2 (Couch to Consistency); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 38 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 4:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (1/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (2/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (3/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (4/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (5/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (6/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (7/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (8/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (9/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (10/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (11/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (12/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (13/15) |
| work | 2:00 min | 25-27 | 3 | 2k +20..+26 s/500 m | - | 2 min Schlagzahl 26, gleicher Druck, schnellere Frequenz (14/15) |
| work | 2:00 min | 21-23 | 2 | 2k +25..+30 s/500 m | - | 2 min Schlagzahl 22, locker (15/15) |
| cooldown | 4:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Grundlage 40 Minuten mit Antritten (`grundlage-antritte-40`)

- Erklärung: 40 Minuten UT2, am Ende jedes 5-Minuten-Blocks 10 kräftige Schläge, danach sofort wieder locker.
- Zweck/Bereich: UT2 mit kurzen Kraftimpulsen gegen Monotonie (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic, power
- Belegstatus: angepasst: Concept2 5k-Plan ('power 20' alle 5 min in lockeren Fahrten); hier 10 Schläge statt 20 und 40 min; Concept2 'stroke rate tens' als verwandte Form; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Training for a 5K Rowing Ergometer Test ('power 20' every 5 min in steady rows); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 50 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (1/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (2/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (3/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (4/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (5/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (6/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (7/8) |
| work | 5:00 min | 18-22 | 2 | 2k +25..+30 s/500 m | - | Block 5 min UT2, am Ende 10 kräftige Schläge (8/8) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Schlagzahl-Zehner, 20 Minuten (`technik-schlagzahl-zehner`)

- Erklärung: 20 Minuten locker; jede Minute 10 Schläge mit 4 Schlägen pro Minute mehr, ohne den Druck zu erhöhen, dann zurück.
- Zweck/Bereich: Rhythmus und Frequenzkontrolle bei gleicher Intensität, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, technique, beginner-friendly, time-efficient
- Belegstatus: direkt: Concept2 'Low Stroke Rates' (stroke rate tens: jede Minute 10 Schläge mit +4 spm ohne Intensitätsänderung); Dauer 20 min und Grundfrequenz 20 eigene Wahl; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 30 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 5:00 min | 19-24 | 2 | 2k +25..+30 s/500 m | - | Block 5 min bei Schlagzahl 20; jede Minute 10 Schläge mit Schlagzahl 24, gleicher Druck (1/4) |
| work | 5:00 min | 19-24 | 2 | 2k +25..+30 s/500 m | - | Block 5 min bei Schlagzahl 20; jede Minute 10 Schläge mit Schlagzahl 24, gleicher Druck (2/4) |
| work | 5:00 min | 19-24 | 2 | 2k +25..+30 s/500 m | - | Block 5 min bei Schlagzahl 20; jede Minute 10 Schläge mit Schlagzahl 24, gleicher Druck (3/4) |
| work | 5:00 min | 19-24 | 2 | 2k +25..+30 s/500 m | - | Block 5 min bei Schlagzahl 20; jede Minute 10 Schläge mit Schlagzahl 24, gleicher Druck (4/4) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Pausendrill: Arme vorne, Körper vorne (`technik-pausendrill`)

- Erklärung: Technikeinheit mit Pausen im Vorrollen: erst Pause bei gestreckten Armen, dann zusätzlich bei vorgelehntem Körper, dazwischen ganze Schläge zum Verbinden.
- Zweck/Bereich: Technik: Reihenfolge Arme-Körper-Beine im Vorrollen, ruhige Haltung (Puls unter ca. 65 % HFmax, Pulszone 1-2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, technique, beginner-friendly, time-efficient
- Belegstatus: angepasst: Concept2 Rowing Drills (Pausen zur Kontrolle der Reihenfolge Beine-Rücken-Arme, dann flüssig verbinden), Breaking Muscle (Pausenpunkte Endzug, Körper vorne, Arme vorne, 1/4 Rollweg); Pausendauer 2 s und Blocklängen eigene Festlegung; keine Tempovorgabe, da Drills die Pace verfälschen
- Quellen: Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Breaking Muscle - Two Drills to Polish Your Pulls on the Rower (E. Tomek; pause drill: finish, body over, arms away, 1/4 slide); secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 27 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 3:00 min | 14-18 | 1 | - | - | Drill 1 (3 min): nach dem Endzug Arme strecken, 2 s Pause, dann weiter vorrollen |
| work | 2:00 min | 18-20 | 2 | - | - | Ganze Schläge (2 min): Reihenfolge Arme, Körper, Beine flüssig verbinden |
| work | 3:00 min | 14-18 | 1 | - | - | Drill 2 (3 min): Pause bei vorgelehntem Körper (Arme gestreckt, Knie noch unten), 2 s |
| work | 2:00 min | 18-20 | 2 | - | - | Ganze Schläge (2 min): Reihenfolge beibehalten |
| work | 3:00 min | 12-16 | 1 | - | - | Drill 3 (3 min): Doppelpause, erst Arme vorne, dann Körper vorne, je 2 s |
| work | 5:00 min | 18-20 | 2 | 2k +28..+33 s/500 m | - | Ganze Schläge (5 min): ruhig bei Schlagzahl 18-20, Gefühl der Pausen mitnehmen |
| cooldown | 4:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Pick-Drill und Grundlage (`technik-pick-drill`)

- Erklärung: Den Schlag von hinten aufbauen: nur Arme, Arme und Körper, halber Rollweg, ganzer Rollweg; danach 15 Minuten ruhige Grundlage.
- Zweck/Bereich: Technik: Schlagaufbau und Reihenfolge, danach UT2 (Puls ca. 50-70 % HFmax, Pulszone 1-2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, technique, beginner-friendly
- Belegstatus: direkt: row2k Erg Pick Drill (Arme, dann Körper, dann 1/2- und 3/4-Rollweg, dann ganz) und Concept2 'Arms and Body Rowing'; Dauer je Stufe (je 1-2 min) und anschliessende Grundlage eigene Festlegung; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: row2k - Taking Drills Indoors: Erg Pick Drill-ing (J. FX Flynn); secondary source; Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 29 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 3:00 min | 16-20 | 1 | - | - | Einrudern: ganz locker |
| work | 1:00 min | 20-26 | 1 | - | - | Pick 1 (1 min): nur Arme, Körper bleibt leicht zurückgelehnt, Griff auf gleicher Höhe |
| work | 2:00 min | 18-24 | 1 | - | - | Pick 2 (2 min): Arme und Körper, Beine bleiben gestreckt |
| work | 2:00 min | 18-22 | 1 | - | - | Pick 3 (2 min): halber Rollweg, Arme und Körper zuerst |
| work | 2:00 min | 18-22 | 2 | - | - | Pick 4 (2 min): ganzer Rollweg, Reihenfolge beibehalten |
| work | 15:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Grundlage 15 min, Schlagzahl 18-20, Reihenfolge sauber |
| cooldown | 4:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Feet-out-Rudern (`technik-feet-out`)

- Erklärung: Blöcke ohne Fussgurte bei niedriger Schlagzahl: wer am Endzug nicht aus dem Rumpf hält, hebt ab. Dazwischen normale Schläge mit Gurten.
- Zweck/Bereich: Technik: Rumpfspannung am Endzug, Druck über die Füsse, ruhiges Vorrollen (Puls ca. 50-70 % HFmax, Pulszone 1-2)
- Niveau: Fortgeschritten · Kategorie: Technik & Rhythmus · Tags: easy, technique, time-efficient
- Belegstatus: angepasst: Concept2 'The Necessity of Foot Straps' (ohne Gurte rudern, damit die Bauchmuskeln den Endzug halten; Schlag wird etwas kürzer); niedrige Frequenz 16-20 nach Coaching-Hinweisen; Blocklängen eigene Festlegung; nie hart ohne Gurte
- Quellen: Concept2 - The Necessity of Foot Straps (feet-out drill); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 30 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 3:00 min | 16-20 | 1 | - | - | Ohne Gurte (3 min): Füsse lose auf dem Brett, Schlagzahl 16-20, nicht hart ziehen (1/4) |
| work | 2:00 min | 18-20 | 2 | 2k +28..+33 s/500 m | - | Mit Gurten (2 min): gleiche Haltung am Endzug (1/4) |
| work | 3:00 min | 16-20 | 1 | - | - | Ohne Gurte (3 min): Füsse lose auf dem Brett, Schlagzahl 16-20, nicht hart ziehen (2/4) |
| work | 2:00 min | 18-20 | 2 | 2k +28..+33 s/500 m | - | Mit Gurten (2 min): gleiche Haltung am Endzug (2/4) |
| work | 3:00 min | 16-20 | 1 | - | - | Ohne Gurte (3 min): Füsse lose auf dem Brett, Schlagzahl 16-20, nicht hart ziehen (3/4) |
| work | 2:00 min | 18-20 | 2 | 2k +28..+33 s/500 m | - | Mit Gurten (2 min): gleiche Haltung am Endzug (3/4) |
| work | 3:00 min | 16-20 | 1 | - | - | Ohne Gurte (3 min): Füsse lose auf dem Brett, Schlagzahl 16-20, nicht hart ziehen (4/4) |
| work | 2:00 min | 18-20 | 2 | 2k +28..+33 s/500 m | - | Mit Gurten (2 min): gleiche Haltung am Endzug (4/4) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Ratio-Training: schneller Durchzug, langes Vorrollen (`technik-ratio-1-3`)

- Erklärung: Drei Blöcke zu 8 Minuten bei Schlagzahl 18-20 mit Zählrhythmus: Durchzug auf 1, Vorrollen auf 2-3-4. Zum Schluss 1 Minute mit möglichst wenig Schlägen.
- Zweck/Bereich: Rhythmus: Verhältnis Durchzug zu Vorrollen, Entspannung im Vorrollen, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, technique, beginner-friendly
- Belegstatus: angepasst: Concept2 Rowing Drills (Zählrhythmus: Durchzug auf 1, Vorrollen auf 2-4), Concept2 'Low Stroke Rates' (Drill 'fewest strokes', 30 s bis 1 min), Wolfson (Ratio im UT2); Blocklängen eigene Festlegung; Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 36 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 8:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Ratio-Block 8 min: Durchzug auf 1, Vorrollen auf 2-3-4, Schlagzahl 18-20 (1/3) |
| rest | 1:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern |
| work | 8:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Ratio-Block 8 min: Durchzug auf 1, Vorrollen auf 2-3-4, Schlagzahl 18-20 (2/3) |
| rest | 1:00 min | 16-20 | 1 | - | aktiv | Pause: locker weiterrudern |
| work | 8:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Ratio-Block 8 min: Durchzug auf 1, Vorrollen auf 2-3-4, Schlagzahl 18-20 (3/3) |
| work | 1:00 min | 10-15 | 1 | - | - | 1 min so wenig Schläge wie möglich, ohne anzuhalten (unter 15?) |
| cooldown | 4:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Regeneration 20 Minuten (`regeneration-20`)

- Erklärung: 20 Minuten sehr locker nach einem harten Tag: ganz leicht beginnen, in der Mitte etwas zügiger, locker ausrollen.
- Zweck/Bereich: Regeneration / aktive Erholung (Puls ca. 50-60 % HFmax, Pulszone 1)
- Niveau: Einsteiger · Kategorie: Regeneration · Tags: easy, recovery, beginner-friendly, time-efficient
- Belegstatus: direkt: Concept2 'The Art of Recovery' (10-20 min aktive Erholung, Start 40+ s/500 m langsamer als 2k, langsam steigern Richtung 20-30 s langsamer) und Concept2 Zone 1 (50-60 % HFmax, sehr leicht); Obergrenze hier bei 2k +32 s gehalten, damit es Erholung bleibt
- Quellen: Concept2 - The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace); Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 20 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | 2k +40..+50 s/500 m | - | Einrudern: ganz leicht, 40 s und mehr langsamer als 2k-Tempo |
| work | 10:00 min | 18-20 | 1 | 2k +32..+40 s/500 m | - | Locker 10 min: langsam steigern, Puls bleibt niedrig |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker, Schultern lösen |

## Regeneration 4 x 1500 m (`regeneration-4x1500`)

- Erklärung: Vier lockere Stücke zu 1500 m mit 3 Minuten Pause; gut nach Wettkampf oder harter Woche.
- Zweck/Bereich: Regeneration / aktive Erholung (Puls ca. 50-60 % HFmax, Pulszone 1)
- Niveau: Einsteiger · Kategorie: Regeneration · Tags: easy, recovery, beginner-friendly
- Belegstatus: direkt: Concept2 '8 Classic Running Workouts to Row' (Rest and recovery: 'an easy 30-45 minutes or 4 x 1500 m with 3 minutes rest'); Tempo nach Concept2 'Art of Recovery' eingegrenzt; Pause als lockeres Weiterrudern eigene Wahl
- Quellen: Concept2 - 8 Classic Running Workouts to Row (5k conversational 24-26 spm; long row; rest and recovery 30-45 min or 4 x 1500 m / 3 min); Concept2 - The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace); Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 48 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 4:00 min | 16-20 | 1 | - | - | Einrudern: ganz locker |
| work | 1500 m | 18-20 | 1 | 2k +35..+45 s/500 m | - | 1500 m locker, Schlagzahl 18-20 (1/4) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause 3 min: ganz locker weiterrudern oder stehen |
| work | 1500 m | 18-20 | 1 | 2k +35..+45 s/500 m | - | 1500 m locker, Schlagzahl 18-20 (2/4) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause 3 min: ganz locker weiterrudern oder stehen |
| work | 1500 m | 18-20 | 1 | 2k +35..+45 s/500 m | - | 1500 m locker, Schlagzahl 18-20 (3/4) |
| rest | 3:00 min | 16-20 | 1 | - | aktiv | Pause 3 min: ganz locker weiterrudern oder stehen |
| work | 1500 m | 18-20 | 1 | 2k +35..+45 s/500 m | - | 1500 m locker, Schlagzahl 18-20 (4/4) |
| cooldown | 3:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Einstieg: 1-2-3-2-1 Minuten (`einsteiger-1-2-3-2-1`)

- Erklärung: Erste Einheit für Neulinge: 1, 2, 3, 2 und 1 Minute locker rudern, dazwischen jeweils 1 Minute Pause.
- Zweck/Bereich: Gewöhnung an Gerät und Bewegung, sehr leicht (Puls ca. 50-70 % HFmax, Pulszone 1-2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, time-efficient
- Belegstatus: direkt: Concept2 Couch to Consistency Woche 1 Tag 1 (1 min easy, 1 min rest, 2, 1, 3, 1, 2, 1, 1 min easy); Ein- und Ausrudern als Armzug-Gewöhnung (Concept2 'Arms and Body Rowing') ergänzt
- Quellen: Concept2 - Beginner's Training Plan for Concept2 (Couch to Consistency); Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only)
- Geschätzte Dauer: ca. 17 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 2:00 min | 16-22 | 1 | - | - | Einrudern (2 min): nur Arme und Körper, dann ganze Schläge |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (1/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 2:00 min | 18-24 | 2 | - | - | 2 min locker rudern (2/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 3:00 min | 18-24 | 2 | - | - | 3 min locker rudern (3/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 2:00 min | 18-24 | 2 | - | - | 2 min locker rudern (4/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (5/5) |
| cooldown | 2:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

## Einstieg: 90 Sekunden rudern, 30 Sekunden locker (`einsteiger-90-30`)

- Erklärung: Etwa 2000 m für Neulinge: abwechselnd 90 Sekunden angenehm rudern und 30 Sekunden ganz locker oder Pause, sechs Runden.
- Zweck/Bereich: Gewöhnung, aerobe Grundlage für Einsteiger (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, time-efficient
- Belegstatus: angepasst: Concept2 Couch to Consistency Woche 1 Tag 2 (2000 m, abwechselnd 90 s 'comfortable' und 30 s 'easy or rest'); hier zeitbasiert mit 6 Runden (ca. 2000 m bei Einsteigertempo um 2:30/500 m), da die App nur Zeit oder Distanz je Phase kennt
- Quellen: Concept2 - Beginner's Training Plan for Concept2 (Couch to Consistency)
- Geschätzte Dauer: ca. 18 min (Distanzphasen mit 2k-Referenz 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 3:00 min | 16-22 | 1 | - | - | Einrudern: ganz locker |
| work | 1:30 min | 20-24 | 2 | - | - | 90 s angenehm rudern (1/6) |
| rest | 0:30 min | 16-20 | 1 | - | aktiv | 30 s ganz locker oder kurz anhalten |
| work | 1:30 min | 20-24 | 2 | - | - | 90 s angenehm rudern (2/6) |
| rest | 0:30 min | 16-20 | 1 | - | aktiv | 30 s ganz locker oder kurz anhalten |
| work | 1:30 min | 20-24 | 2 | - | - | 90 s angenehm rudern (3/6) |
| rest | 0:30 min | 16-20 | 1 | - | aktiv | 30 s ganz locker oder kurz anhalten |
| work | 1:30 min | 20-24 | 2 | - | - | 90 s angenehm rudern (4/6) |
| rest | 0:30 min | 16-20 | 1 | - | aktiv | 30 s ganz locker oder kurz anhalten |
| work | 1:30 min | 20-24 | 2 | - | - | 90 s angenehm rudern (5/6) |
| rest | 0:30 min | 16-20 | 1 | - | aktiv | 30 s ganz locker oder kurz anhalten |
| work | 1:30 min | 20-24 | 2 | - | - | 90 s angenehm rudern (6/6) |
| cooldown | 3:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

<!-- ergaenzung-trainingsplaene:start -->

## Ergänzung 26.11.2026: Programme für die Trainingspläne

Nachgetragen, weil die Plan-Recherche (`docs/trainingsplaene/RECHERCHE.md`, Abschnitt 3.1) diese Bausteine vermisst hat. Erzeugt mit `docs/plans-new/generators/gen_grundlage_ergaenzung.py`. Statt einer frei wählbaren Distanz (`grundlage-distanz`) gibt es die festen Stufen 6000 und 12 000 m (5000, 8000 und 10 000 m bestehen schon).

### Erste Einheit: 5 x 1 und 2 x 5 Minuten (`einsteiger-5x1-2x5`)

- Erklärung: Die allererste Einheit: fünfmal 1 Minute locker rudern mit 1 Minute Pause, danach zweimal 5 Minuten locker mit 3 Minuten Pause. Rund 15 Minuten Rudern.
- Zweck/Bereich: Gewöhnung an Gerät und Bewegung, sehr leicht (Puls ca. 50-70 % HFmax, Pulszone 1-2); Dämpfer auf 4 oder tiefer
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, time-efficient
- Belegstatus: angepasst: British Rowing Go Row Indoor Beginner, Woche 1 (5 x 1 min und 2 x 5 min locker, Schlagzahl 18-24, Dämpfer höchstens 4); Pausen 1 bzw. 3 min wie im Vorschlag der Plan-Recherche (RECHERCHE.md 3.1); Ein- und Ausrudern auf je 1-2 min gekürzt (kein langes Einrudern in der ersten Einheit)
- Quellen: British Rowing - Go Row Indoor – Beginner Training Plan (8 weeks; week 1: 5 x 1 min and 2 x 5 min easy, rate 18-24, damper 4 or lower); Concept2 - Beginner's Training Plan for Concept2 (Couch to Consistency)
- Geschätzte Dauer: ca. 28 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 1:00 min | 16-20 | 1 | - | - | Einrudern (1 min): nur Arme und Körper, dann ganze Schläge |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (1/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (2/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (3/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (4/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause 1 min: stehen, durchatmen |
| work | 1:00 min | 18-24 | 2 | - | - | 1 min locker rudern (5/5) |
| rest | 3:00 min | - | 1 | - | stehen | Pause 3 min: stehen, trinken |
| work | 5:00 min | 18-22 | 2 | - | - | 5 min locker und gleichmässig (1/2) |
| rest | 3:00 min | - | 1 | - | stehen | Pause 3 min: stehen, durchatmen |
| work | 5:00 min | 18-22 | 2 | - | - | 5 min locker und gleichmässig (2/2) |
| cooldown | 2:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

### Lockere Grundlage 45 Minuten (`grundlage-locker-45`)

- Erklärung: 45 Minuten gleichmässig im Gesprächstempo bei niedriger Schlagzahl, mit Ein- und Ausrudern.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic
- Belegstatus: angepasst: Wolfson (Ausdauereinheiten 60-90 min in Blöcken von 20-30 min, UT2 18-20 spm) als kürzere Form; Aufbau wie Lockere Grundlage 30 (5 min Ein-, 5 min Ausrudern); schliesst die Lücke zwischen 40 und 60 min. Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 45 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 35:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Grundlage UT2 35 min, Gesprächstempo, Schlagzahl 18-20 |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

### Grundlage 6000 m (`grundlage-6000m-ut2`)

- Erklärung: 6 km ruhig im UT2 bei Schlagzahl 18-22; Zwischenstufe zwischen 5000 und 8000 m.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, c2-ranked
- Belegstatus: angepasst: Beginner Pete Plan (Grundlagenfahrt wächst um 500 m pro Woche von 5000 m an); Distanzstufe 6000 m statt frei wählbarer Distanz, Schlagzahl und Tempo wie Grundlage 10 000 m. Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: The Pete Plan (thepeteplan.wordpress.com) - Beginner Training (Beginner Pete Plan: 2 x 5000 m steady per week, +500 m per week); training blog, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 34 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 6 000 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | 6 000 m UT2, Schlagzahl 18-22, gleichmässig |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

### Grundlage 12 000 m (`grundlage-12000m-ut2`)

- Erklärung: 12 km ruhig im UT2 bei Schlagzahl 18-22; die längste Grundlagenfahrt im Beginner Pete Plan.
- Zweck/Bereich: UT2 / aerobe Grundlage, Gesprächstempo (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic
- Belegstatus: angepasst: Beginner Pete Plan (Grundlage 5000 m, +500 m pro Woche bis 12 000 m); Schlagzahl und Tempo wie Grundlage 10 000 m. Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: The Pete Plan (thepeteplan.wordpress.com) - Beginner Training (Beginner Pete Plan: 2 x 5000 m steady per week, +500 m per week); training blog, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 58 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 12 000 m | 18-22 | 2 | 2k +25..+30 s/500 m | - | 12 000 m UT2, Schlagzahl 18-22, gleichmässig |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

### Lange Grundlage 2 Stunden (4 x 30) (`langdistanz-ut2-120`)

- Erklärung: Zwei Stunden UT2 in vier Blöcken zu 30 Minuten bei Schlagzahl 18-20, kurze Trink- und Esspausen dazwischen (rund 24-26 km).
- Zweck/Bereich: Lange aerobe Grundlage für Marathon und Langdistanz, Verpflegung üben (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: easy, aerobic
- Belegstatus: angepasst: Concept2 Marathonplan (lange UT2-Fahrt wächst bis 28-34 km in den Wochen 9-12, UT2 = 5k-Tempo +18-22 s); Blöcke zu 30 min wie Wolfson (20-30-min-Blöcke); Pausen 1 min eigene Annahme. Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 1 and p. 11; Concept2 - Heart Rate Training with Your Concept2 Erg; Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 136 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (1/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (2/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (3/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (4/4) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

### Lange Grundlage 2,5 Stunden (5 x 30) (`langdistanz-ut2-150`)

- Erklärung: Zweieinhalb Stunden UT2 in fünf Blöcken zu 30 Minuten bei Schlagzahl 18-20, Trink- und Esspausen dazwischen (rund 30-32 km). Längste Vorbereitungsfahrt vor dem Marathon.
- Zweck/Bereich: Längste aerobe Einheit der Marathonvorbereitung, Verpflegung und Sitzen über lange Zeit üben (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: easy, aerobic
- Belegstatus: angepasst: Concept2 Marathonplan (längste Fahrten 32-34 km in den Wochen 11-12); Blöcke zu 30 min wie Wolfson; Pausen 1 min eigene Annahme. Pace-Offset abgeleitet aus Concept2-Tabelle (relativ zum 5k-Tempo) und 5k = 2k + 7-8 s (Faster Masters)
- Quellen: Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 1 and p. 11; Concept2 - Heart Rate Training with Your Concept2 Erg; Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source
- Geschätzte Dauer: ca. 167 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (1/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (2/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (3/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (4/5) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 30:00 min | 18-20 | 2 | 2k +25..+30 s/500 m | - | Block UT2 30 min, Schlagzahl 18-20 (5/5) |
| cooldown | 5:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

### Halbmarathon-Tempo 50 Minuten (`langdistanz-hmp-50`)

- Erklärung: 50 Minuten am Stück im angestrebten Halbmarathon- bzw. Marathontempo, mit Ein- und Ausrudern.
- Zweck/Bereich: Renntempo über lange Zeit halten, obere Grundlage bis knapp unter Schwelle (Puls ca. 75-85 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Langdistanz · Tags: moderate, aerobic, race-pace
- Belegstatus: direkt: Concept2 Halbmarathonplan (50 min im Halbmarathon-Tempo in der zweiten Planhälfte, HMP = 5k +8..12 s, 75-85 % HFmax) und Marathonplan (50 min im Marathontempo); Schlagzahl 22-26 wie Halbmarathon-Tempo 2 x 20; Pace-Offset abgeleitet mit 5k = 2k + 7-8 s
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Faster Masters Rowing - How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg
- Geschätzte Dauer: ca. 64 min (Distanzphasen mit 2:00/500 m geschätzt)

| Typ | Dauer/Distanz | spm | Pulszone | Tempo | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | - | - | Einrudern: locker, steigernd, am Ende kurze Antritte |
| work | 50:00 min | 22-26 | 3 | 2k +15..+20 s/500 m | - | 50 min im Halbmarathon-Tempo, Schlagzahl 22-26, gleichmässig |
| cooldown | 6:00 min | 16-20 | 1 | - | - | Ausrudern: ganz locker |

<!-- ergaenzung-trainingsplaene:end -->

## Quellenliste

- Concept2: Heart Rate Training with Your Concept2 Erg. https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (2025-04-17)
- Concept2: Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks). https://www.concept2.com/training/plans/half-marathon-row-training-plan (ohne Datum auf der Seite)
- Concept2: Marathon Row Training Plan (pace and heart rate guide, 16 weeks). https://www.concept2.com/training/plans/marathon-row-training-plan (ohne Datum auf der Seite)
- Faster Masters Rowing: How to Set Target Erg Splits (5k target = 2k pace + 7-8 s); coaching site, secondary source. https://fastermastersrowing.com/how-to-set-target-erg-splits/ (ohne Datum auf der Seite)
- Wolfson College Boat Club, University of Cambridge: Erging (Wolfson College Boat Club training guide), sections 1.5-1.6; club guide, secondary source. https://www.wolfson.cam.ac.uk/sites/default/files/2019-11/wcbc_erging_0.pdf (2019)
- Sportscience (sportsci.org): Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 1 and p. 11. https://sportsci.org/2009/ss.htm (2009)
- The Pete Plan (thepeteplan.wordpress.com): The Pete Plan (steady distance ~8-15k, min. 22 spm, max. 25 spm, at least 10 s/500 m slower than endurance intervals); training blog, secondary source. https://thepeteplan.wordpress.com/the-pete-plan/ (ohne Datum auf der Seite)
- The Pete Plan (thepeteplan.wordpress.com): Beginner Training (Beginner Pete Plan: 2 x 5000 m steady per week, +500 m per week); training blog, secondary source. https://thepeteplan.wordpress.com/beginner-training/ (ohne Datum auf der Seite)
- Concept2: Low Stroke Rates: Rowing Faster by Going Slower. https://www.concept2.com/blog/low-stroke-rates-rowing-faster-by-going-slower (2020-01-31)
- Concept2: Rowing Stroke Rate Explained. https://www.concept2.com/news/rowing-stroke-rate-explained (2017-12-01)
- Concept2: Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only). https://www.concept2.com/training/rowing-drills (ohne Datum auf der Seite)
- Concept2: The Necessity of Foot Straps (feet-out drill). https://www.concept2.com/blog/the-necessity-of-foot-straps (2015-06-12)
- row2k: Taking Drills Indoors: Erg Pick Drill-ing (J. FX Flynn); secondary source. https://www.row2k.com/features/5677/taking-drills-indoors-erg-pick-drilling/ (2021-12-14)
- Breaking Muscle: Two Drills to Polish Your Pulls on the Rower (E. Tomek; pause drill: finish, body over, arms away, 1/4 slide); secondary source. https://breakingmuscle.com/two-drills-to-polish-your-pulls-on-the-rower/ (2021-11-22)
- Concept2: The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace). https://www.concept2.com/blog/the-art-of-recovery-part-i (2011-05-24)
- Concept2: 8 Classic Running Workouts to Row (5k conversational 24-26 spm; long row; rest and recovery 30-45 min or 4 x 1500 m / 3 min). https://www.concept2.com/blog/8-classic-running-workouts-to-row (2019-10-09)
- Concept2: Beginner's Training Plan for Concept2 (Couch to Consistency). https://www.concept2.com/training/plans/couch-to-consistency (ohne Datum auf der Seite)
- Concept2: Training for a 5K Rowing Ergometer Test ('power 20' every 5 min in steady rows). https://www.concept2.com/training/plans/5k-erg-test (ohne Datum auf der Seite)
- British Rowing: Go Row Indoor – Beginner Training Plan (8 weeks; week 1: 5 x 1 min and 2 x 5 min easy, rate 18-24, damper 4 or lower). https://www.britishrowing.org/wp-content/uploads/2016/10/BR_Go_Row_A4_Beginners_Training_Plan_P3.pdf (2016-10)

## Sportmedizinische Prüfung des Bestands (29.11.2026)

Geprüft mit derselben Regel wie die neuen Familien (`puls.md` und `schwellenprozent.md`, je Abschnitt „Sportmedizinische
Prüfung (29.11.2026)“; Belege ACSM 2011, ACSM-Screening 2015 (Riebe et al.), Seiler et al. 2013, Buchheit & Laursen 2013):
Einsteiger überwiegend in Zone 1-2; Zone 4 bzw. über 100 % der Schwelle nur nach mindestens 10 min Einrudern und mit
Pausen von mindestens 50 % der Belastung, sonst entschärfen oder Niveau heben. Bei Fortgeschritten und Leistung gilt
für Zone 4 ebenfalls ≥ 10 min Einrudern; kurze Pausen zwischen Schwellenblöcken unter der Schwelle (z. B. 4 x 8 min /
2 min bei Seiler et al. 2013) bleiben, Pausen ≥ 50 % gelten dort für Intervalle über der Schwelle. Die ids bleiben.
Die Phasenangaben in den Abschnitten oben sind der Stand vor dieser Prüfung; massgeblich ist die JSON-Datei.

| Programm | vorher → nachher | Grund |
|---|---|---|
| `frequenzleiter-18-24` (Bestand, `plans.json`) | Tempo 2k +12..19 s → +18..25 s; Zone 3 → Zone 2 bei Schlagzahl 18-22, Zone 3 nur bei 24 | Einsteiger: 20 min Zone 3 nahe Schwellentempo. Technik-Einheit; das Tempo bleibt gleich, nur die Schlagzahl wechselt. |

**Geprüft und unverändert**: `grundlage-frequenzwechsel-22-26` (14 von 38 min in Zone 3, keine Zone 4).
