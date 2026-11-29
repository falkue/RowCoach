# Neue Programme, Familie Puls (puls-geführte Programme)

Stand 29.11.2026. 45 neue Programme für RowCoach, bei denen in den Belastungsphasen die **Pulszone führt** und das Tempo frei ist. Erzeugt mit einem Python-Skript (Phasen ausgerollt, automatische Prüfungen: ids, Tags, Ein-/Ausrudern, `time-efficient` ≤ 30 min, keine Puls-Stufe unter 5 min, Zone 4 nur bei Leistung, Einsteiger höchstens 8 min Zone 3).

## Neues Feld `hrLead`

- Arbeitsphasen (und hier auch Ein-/Ausrudern) haben `"hrLead": true` und `hrZone`, **kein** `paceOffsetMinS/MaxS` und eine weite Schlagzahl (Zone 1: 16-20, Zone 2: 18-22, Zone 3: 20-24, Zone 4: 22-26 spm).
- Ausnahmen mit engem Schlagzahlfenster (2-3 spm), weil die Schlagzahl dort das Übungsziel ist: `puls-einstieg-schlagzahl-z2`, `puls-technik-r18-24-wechsel`, `puls-technik-ratio-z2`, `puls-technik-z2-60`, `puls-kraft-r16-z3`, `puls-langdistanz-rate-cap-r20`.
- Pausen (`kind: rest`) haben `hrZone: 1` ohne `hrLead`.
- **Hinweis für die App**: `WorkoutPlan.swift` kennt `hrLead` heute nicht (CodingKeys ohne `hrLead`); der Decoder ignoriert das Feld. Bis die App es auswertet, verhalten sich diese Programme wie Programme ohne Tempovorgabe mit Pulszone und Schlagzahl. Die Unterteilung "unteres/oberes Zone 2" steht nur im Label, weil `hrZone` ganzzahlig ist.

## Wann Puls-Führung im Rudern sinnvoll ist und wann nicht

**Sinnvoll** – lange, gleichmässige Belastungen, bei denen der Puls ein stabiles Plateau erreicht:

1. **UT2/UT1-Grundlage und Langdistanz.** Rudern-Leitfäden steuern die Grundlage über Pulsbänder: "check that you are within the correct HR band, and adjust your power accordingly" (Wolfson College Boat Club 2019, PDF S. 5; UT2 bis 70 % der Herzfrequenzreserve, 18-20 spm, 60-90 min in Blöcken von 20-30 min). Concept2 beschreibt Zone 2 (60-70 % HFmax) als Steady State, "über 30 Minuten haltbar" (Concept2 2025). Weil rund 80 % der Einheiten erfolgreicher Ausdauersportler locker sind (Seiler 2010, Abstract; Seiler & Tønnessen 2009, PDF S. 10: 91 % der Trainingszeit unter VT1), ist gerade der grösste Teil des Trainings für Puls-Führung geeignet. Der Nutzen: "locker" bleibt locker, auch wenn das Tempo an einem Tag nicht passt.
2. **Ermüdung, schlechte Tagesform, Hitze.** Concept2: "On days when you are more fatigued, your heart rate might go higher than normal at a given pace" (Concept2 2025). Bei langer Belastung steigt der Puls bei gleicher Leistung (Cardiac Drift); Achten & Jeukendrup (2003, Abstract) nennen einen "steady increase during exercise" in den meisten Studien und starke Effekte von Flüssigkeitsverlust und Umgebungstemperatur. Montain & Coyle (1992) zeigen im Radsport (2 h bei 62-67 % VO2max, 33 °C), dass Pulsanstieg und Abfall des Schlagvolumens proportional zum Flüssigkeitsverlust sind (r = 0.99); González-Alonso et al. (1997) zeigen, dass Hitze und Flüssigkeitsverlust zusammen das Herzzeitvolumen um 13 % senken. Wer dann das Tempo hält, trainiert unbemerkt eine Zone höher. **Puls halten, Tempo frei** ist hier die richtige Steuerung (Programme `puls-hitze-*`, `puls-tagesform-*`).
3. **Messung der aeroben Entkopplung.** Gleicher Puls, Tempo beobachten: Sinkt das Tempo in der zweiten Hälfte einer gleichmässigen Einheit, ist die aerobe Ausdauer bei dieser Dauer begrenzt. Friel (TrainingPeaks, sekundär) vergleicht erste und zweite Hälfte; unter 5 % gilt als gute aerobe Ausdauer, 5-10 % als begrenzt (Praxis-Faustregel aus Radsport und Lauf, keine validierte Grenze, für Rudern nicht belegt). Maunder, Seiler et al. (2021) beschreiben die zeitliche Verschiebung physiologischer Kennwerte bei langer Belastung als "Durability". Programme `puls-*drift-check*`, `puls-entkopplung-*`, `puls-einstieg-z2-referenz-30`.
4. **Pulsdeckel-Intervalle und Puls-Treppen mit langen Stufen** (≥ 5 min, meist 6-20 min), weil der Puls nachläuft.

**Nicht sinnvoll** – kurze Sprints und Intervalle unter etwa 3 min:

- Der Puls läuft der Belastung **1-3 min nach**. Faster Masters Rowing (sekundär): "Heart rate lags effort, especially in short intervals"; Wolfson (2019, S. 5): "the heart needs some time to rev up to absolute maximum effort". Bei Belastungen um VO2max und darüber erreicht der Puls in kurzen Intervallen sein Plateau gar nicht; Seiler & Tønnessen (2009, PDF S. 10) werteten Intervalle deshalb nach dem **Spitzenpuls pro Intervall** statt nach Zeit in der Zone. Ein 500-m-Sprint oder 1-min-Intervall würde nach Puls viel zu hart begonnen (man drückt, bis der Puls endlich steigt) und wäre vorbei, bevor die Zone erreicht ist.
- Bei kurzen Intervallen steuern deshalb **Tempo (paceOffset), Watt und Schlagzahl**; der Puls ist dort nur Kontrolle danach (Spitzenpuls, Erholung in der Pause). Deshalb gibt es in dieser Familie **keine** Sprints, keine Intervalle unter 5 min und keine Tests auf Bestzeit.
- Auch bei langen Stufen gilt: Die ersten 2-3 min einer neuen Stufe **nicht nach dem Puls drücken** (sonst liegt man danach darüber). Das steht in den Labels.
- Grenzen der Puls-Führung allgemein: kleine Tag-zu-Tag-Schwankung, Einfluss von Temperatur und Flüssigkeit (Achten & Jeukendrup 2003); Zonen aus Formeln (220 - Alter, Tanaka 208 - 0.7 x Alter) sind nur Startwerte. Deshalb Vergleiche (Referenz- und Entkopplungstests) nur unter ähnlichen Bedingungen.

## Pulszonen

`hrZone` nach dem Concept2-5-Zonen-Modell (Concept2-Blog "Heart Rate Training with Your Concept2 Erg", 17.04.2025): Zone 1 = 50-60 % HFmax (Erholung), Zone 2 = 60-70 % (Ausdauer/Steady State), Zone 3 = 70-80 % (aerob), Zone 4 = 80-90 % (anaerobe Schwelle), Zone 5 = 90-100 % (VO2max). Die App verwendet dieselben unteren Grenzen (`HeartRateZones.fractions` = 0.5/0.6/0.7/0.8/0.9, Standard: Herzfrequenzreserve). Im BRIEF stehen um etwa 5 Punkte höhere Grenzen (Zone 2 = 65-75 %); die Zonennummern sind gleich. In den `purpose`-Texten stehen die Concept2-Werte wie bei den bestehenden Programmen. Zuordnung zu den Rudern-Bändern: Zone 1 ≈ UT3/Regeneration, Zone 2 ≈ UT2, Zone 3 ≈ UT1, Zone 4 ≈ AT (Wolfson 2019: UT2 bis 70 %, UT1 70-80 %, AT 80-85 % der Herzfrequenzreserve). Zone 5 wird in dieser Familie nicht verwendet.

**Zonen je Niveau (sportmedizinische Leitplanken):**
- Einsteiger: überwiegend Zone 1-2; Zone 3 nur in einem Programm und nur 6 min (`puls-einstieg-treppe-2-3-2`). Keine Zone 4.
- Fortgeschritten: Zone 1-3, Zone 3 bis 2 x 20 min bzw. 6 x 6 min. Zone 4 nur einmal 8 min in der Pyramide (seit der Prüfung vom 29.11.2026).
- Leistung: Zone 4 in zwei Schwellenprogrammen mit langen Pausen (4 bzw. 6 min). Die Pyramide (8 min Zone 4, langer Abstieg über Zone 3 und 2) ist seit 29.11.2026 Fortgeschritten.

## Methode und Quellenlage

- Recherche-Reihenfolge Zotero → Fundus → Web. **Zotero (`zrag search`/`semantic`)**: in dieser Sitzung nicht nutzbar ("Another Zotero API operation is still in progress", alle fünf Abfragen); kein Zotero-Beleg verwendet. **Fundus** (Projekt `rowcoach`): vorhanden waren Wolfson-Zonen, Seiler-Intensitätsverteilung, Tanaka-Formel, Concept2-Schlagzahlen; zu Cardiac Drift, Puls-Nachlauf und Entkopplung war nichts vorhanden. **Web**: Concept2-Blog (Pulszonen), Wolfson-Leitfaden (PDF gelesen), Seiler & Tønnessen 2009 (PDF gelesen, S. 5 und 10), PubMed-Abstracts (Seiler 2010, Achten & Jeukendrup 2003, Montain & Coyle 1992, González-Alonso et al. 1997, Maunder et al. 2021), TrainingPeaks (Friel, Entkopplung), Faster Masters Rowing.
- **Nicht abrufbar**: British Rowing Plus (Artikel "Why monitor your heart rate?", GB-Rowing-Trainingsmatrix, Dan Moore zur Trainingsintensität) leitet auf die Startseite um; nur Suchauszüge gesehen (u. a. "heart rate can under report the moderate and high intensities due to heart rate lag", Zonen nur als grobe Richtwerte) – deshalb nicht als Quelle eingetragen. Buchheit & Laursen 2013 (HIIT Teil I) nur als Abstract in Fundus, Volltext nicht zugänglich.
- **Primärquelle für 1-3 min Nachlauf im Rudern fehlt**: Die Angabe stützt sich auf Wolfson (Club-Leitfaden), Faster Masters (sekundär) und die Auswertungspraxis bei Seiler & Tønnessen. Eine Studie zur Puls-Kinetik (Trounson et al. 2017, Physiol Rep) zeigt bei *leichter* Belastung schnelle Anstiege (Zeitkonstante 8-27 s); bei höheren Intensitäten ist der Anstieg langsamer – dafür wurde keine rudern-spezifische Zahl gefunden.
- **Belegstatus**: Kein Programm ist "direkt" aus einer Quelle übernommen; puls-geführte Rudern-Programme mit fester Phasenstruktur wurden in den Quellen nicht gefunden. Alle Programme sind "angepasst" (Zonen und Dauern aus Quellen, Struktur selbst gewählt) oder "abgeleitet" (Drift- und Hitze-Formate, Nachlauf).
- **Keine Dubletten**: Zu jedem Programm mit ähnlicher Struktur im Bestand ist in der Erklärung der Unterschied genannt (Puls statt Tempo, andere Blockstruktur).
- Übersetzungen de→en selbst geschrieben (kein lokales Modell nötig).
- **Fundus** (Projekt `rowcoach`, alle `unverified`): fact:2472 (Concept2-Pulszonen), study:1086 (Montain & Coyle 1992), study:1087 (González-Alonso et al. 1997), study:1088 (Achten & Jeukendrup 2003), study:1089 (Maunder et al. 2021), study:1090 (Seiler & Tønnessen 2009, Intervalle nach Spitzenpuls), practice:1004 (Friel, Entkopplung).
- Generator-Skript (nicht im Repo, da nur zwei Dateien erlaubt): Scratchpad der Sitzung, `gen_puls.py`.

## Übersicht

| id | Name | Kategorie | Niveau | Dauer |
|---|---|---|---|---|
| `puls-einstieg-z2-20` | Puls-Einstieg: 12 Minuten Zone 2 | Grundlage | Einsteiger | 20 min |
| `puls-einstieg-3x8` | Zone 2 in 3 x 8 Minuten | Grundlage | Einsteiger | 36 min |
| `puls-einstieg-z2-40` | Zone 2, 40 Minuten in 2 Blöcken | Grundlage | Einsteiger | 40 min |
| `puls-einstieg-deckel-5x5` | Pulsdeckel-Intervalle 5 x 5 Minuten (Zone 2) | Grundlage | Einsteiger | 39 min |
| `puls-einstieg-nachlauf` | Puls-Nachlauf kennenlernen: Wellen Zone 2 / Zone 1 | Technik & Rhythmus | Einsteiger | 38 min |
| `puls-einstieg-treppe-2-3-2` | Puls-Treppe für Einsteiger: Zone 2-3-2 | Grundlage | Einsteiger | 32 min |
| `puls-einstieg-regeneration-20` | Regeneration 20 Minuten, Puls Zone 1 | Regeneration | Einsteiger | 20 min |
| `puls-einstieg-technik-30` | Technik in Zone 2: 4 x 5 Minuten mit Fokus | Technik & Rhythmus | Einsteiger | 30 min |
| `puls-einstieg-schlagzahl-z2` | Schlagzahl steigt, Puls bleibt in Zone 2 | Technik & Rhythmus | Einsteiger | 34 min |
| `puls-einstieg-z2-50` | Zone 2, 50 Minuten in 3 Blöcken | Grundlage | Einsteiger | 50 min |
| `puls-einstieg-drift-check-40` | Drift-Check Einsteiger: 2 x 15 Minuten Zone 2 am Stück | Test | Einsteiger | 40 min |
| `puls-einstieg-progressiv-z1-z2` | Progressiv im Puls: Zone 1, dann Zone 2 | Grundlage | Einsteiger | 34 min |
| `puls-einstieg-z2-referenz-30` | Zone-2-Referenz: 20 Minuten, Tempo notieren | Test | Einsteiger | 30 min |
| `puls-tagesform-einstieg-30` | Schlechte Tagesform: Puls halten, Tempo frei (30 Minuten) | Regeneration | Einsteiger | 30 min |
| `puls-z2-60-2x22` | Zone 2, 60 Minuten (2 x 22) | Grundlage | Fortgeschritten | 60 min |
| `puls-z2-75-4x15` | Zone 2, 75 Minuten (4 x 15) | Langdistanz | Fortgeschritten | 76 min |
| `puls-z2-90-3x24` | Zone 2, 90 Minuten (3 x 24) | Langdistanz | Fortgeschritten | 91 min |
| `puls-treppe-2-3-2-45` | Puls-Treppe Zone 2-3-2, 45 Minuten | Grundlage | Fortgeschritten | 45 min |
| `puls-ut1-2x20` | UT1 nach Puls: 2 x 20 Minuten Zone 3 | Grundlage | Fortgeschritten | 57 min |
| `puls-deckel-6x6-z3` | Pulsdeckel-Intervalle 6 x 6 Minuten (Zone 3) | Grundlage | Fortgeschritten | 59 min |
| `puls-entkopplung-2x25` | Entkopplungs-Test: 50 Minuten Zone 2 am Stück | Test | Fortgeschritten | 65 min |
| `puls-drift-check-z3-40` | Drift-Check UT1: 2 x 15 Minuten Zone 3 am Stück | Test | Fortgeschritten | 43 min |
| `puls-hitze-z2-50` | Hitze: Zone 2 halten, Tempo frei (3 x 13) | Grundlage | Fortgeschritten | 53 min |
| `puls-aktive-erholung-35` | Aktive Erholung 35 Minuten, Zone 1 | Regeneration | Fortgeschritten | 35 min |
| `puls-erholung-technik-40` | Erholung mit Technik: 4 x 8 Minuten Zone 1 | Regeneration | Fortgeschritten | 42 min |
| `puls-technik-r18-24-wechsel` | Gleicher Puls, andere Schlagzahl: 18 / 24 im Wechsel | Technik & Rhythmus | Fortgeschritten | 50 min |
| `puls-technik-ratio-z2` | Ratio in Zone 2: 3 x 12 Minuten | Technik & Rhythmus | Fortgeschritten | 51 min |
| `puls-wechsel-z2-z3-60` | Puls-Wechsel Zone 2 / Zone 3, 60 Minuten | Grundlage | Fortgeschritten | 63 min |
| `puls-pyramide-1-2-3-2-1` | Puls-Pyramide Zone 1-2-3-2-1 | Grundlage | Fortgeschritten | 55 min |
| `puls-progressiv-70` | Progressiv im Puls, 70 Minuten | Langdistanz | Fortgeschritten | 73 min |
| `puls-treppe-1-2-3-45` | Puls-Treppe aufwärts: Zone 1-2-3, 45 Minuten | Grundlage | Fortgeschritten | 45 min |
| `puls-kraft-r16-z3` | Kraftausdauer Schlagzahl 16-18 in Zone 3 | Technik & Rhythmus | Fortgeschritten | 52 min |
| `puls-z2-90-76-am-stueck` | Lange Grundlage 90 Minuten, davon 76 am Stück | Langdistanz | Leistung | 90 min |
| `puls-entkopplung-2x30` | Entkopplungs-Test lang: 2 x 30 Minuten Zone 2 am Stück | Test | Leistung | 75 min |
| `puls-schwelle-4x10-z4` | Schwelle nach Puls: 4 x 10 Minuten Zone 4 | Schwelle | Leistung | 72 min |
| `puls-pyramide-2-3-4-3-2` | Puls-Pyramide Zone 2-3-4-3-2 | Schwelle | Fortgeschritten | 60 min |
| `puls-schwelle-2x20-z4` | Schwelle nach Puls: 2 x 20 Minuten unteres Zone 4 | Schwelle | Leistung | 66 min |
| `puls-ut1-3x20` | UT1 nach Puls: 3 x 20 Minuten Zone 3 | Grundlage | Leistung | 80 min |
| `puls-hitze-lang-80` | Hitze lang: 5 x 12 Minuten Zone 2 | Langdistanz | Leistung | 79 min |
| `puls-regeneration-45` | Regeneration 45 Minuten, Zone 1 | Regeneration | Leistung | 45 min |
| `puls-technik-z2-60` | Technik in Zone 2: 5 x 10 Minuten mit Fokus | Technik & Rhythmus | Leistung | 60 min |
| `puls-langdistanz-treppe-90` | Langdistanz-Treppe Zone 2-3-2, 90 Minuten | Langdistanz | Leistung | 90 min |
| `puls-wechsel-15-5-langdistanz` | Langdistanz mit Zone-3-Einschüben: 3 x (15 + 5) + 15 | Langdistanz | Leistung | 88 min |
| `puls-z3-50-am-stueck` | Zone 3, 50 Minuten am Stück | Langdistanz | Leistung | 63 min |
| `puls-langdistanz-rate-cap-r20` | Zone 2 mit Schlagzahl-Deckel 20: 4 x 18 Minuten | Langdistanz | Leistung | 85 min |

## Programme

### Puls-Einstieg: 12 Minuten Zone 2 (`puls-einstieg-z2-20`)

- Erklärung: Kurze erste Puls-Einheit: 12 Minuten in Zone 2 rudern, das Tempo ergibt sich aus dem Puls. Einstieg in das puls-geführte Rudern. Die Arbeitsphase ist mit 12 min lang genug, dass sich der Puls nach 2-3 min setzt und dann einige Minuten gehalten wird.
- Zweck/Bereich: UT2 / aerobe Grundlage, Puls-Steuerung kennenlernen (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, time-efficient, hr-led
- Belegstatus: angepasst: Zone 2 = 60-70 % HFmax und 'über 30 Minuten haltbar' (Concept2 2025); Leistung nach Pulsband anpassen (Wolfson 2019, S. 5); Struktur selbst gewählt; kein Tempo vorgegeben (puls-geführt)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Concept2 - Beginner's Training Plan for Concept2 (Couch to Consistency)
- Dauer: ca. 20 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2 in 3 x 8 Minuten (`puls-einstieg-3x8`)

- Erklärung: Drei Blöcke à 8 Minuten in Zone 2 mit 1 Minute lockerem Rudern dazwischen. Kurze Pausen helfen Einsteigern, den Puls wieder in Zone 2 zu bringen, falls er gestiegen ist. 8-min-Blöcke: nach 2-3 min Nachlauf bleiben 5 min echte Steuerung.
- Zweck/Bereich: UT2 / aerobe Grundlage für Einsteiger (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, hr-led
- Belegstatus: angepasst: Zone 2 = 60-70 % HFmax und 'über 30 Minuten haltbar' (Concept2 2025); Leistung nach Pulsband anpassen (Wolfson 2019, S. 5); Struktur selbst gewählt; kein Tempo vorgegeben (puls-geführt)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Concept2 - Beginner's Training Plan for Concept2 (Couch to Consistency)
- Dauer: ca. 36 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/3) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/3) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2, 40 Minuten in 2 Blöcken (`puls-einstieg-z2-40`)

- Erklärung: Zweimal 14 Minuten in Zone 2, dazwischen 2 Minuten stehen und trinken. Die längste Einsteiger-Grundlage nach Zeit vor der 50-min-Einheit. Im zweiten Block wird der Puls bei gleichem Tempo meist höher liegen (Cardiac Drift); dann leichter werden.
- Zweck/Bereich: UT2 / aerobe Grundlage, längere Einsteiger-Einheit (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, hr-led
- Belegstatus: angepasst: Zone 2 = 60-70 % HFmax und 'über 30 Minuten haltbar' (Concept2 2025); Leistung nach Pulsband anpassen (Wolfson 2019, S. 5); Struktur selbst gewählt; kein Tempo vorgegeben (puls-geführt)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Human Kinetics - What is best practice for training intensity and duration distribution in endurance athletes? (Seiler), Int J Sports Physiol Perform 5(3), 276-291, doi:10.1123/ijspp.5.3.276 (abstract: ~80 % of sessions at low intensity)
- Dauer: ca. 40 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 14:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/2) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 14:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/2) |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Pulsdeckel-Intervalle 5 x 5 Minuten (Zone 2) (`puls-einstieg-deckel-5x5`)

- Erklärung: Fünf Blöcke à 5 Minuten bis an die obere Grenze von Zone 2, nie darüber; 1 Minute locker dazwischen. Pulsdeckel-Intervall für Einsteiger: Die Pulsobergrenze ist das Ziel, nicht ein Tempo. 5 min ist die kürzeste Stufe, die mit Puls-Führung Sinn ergibt (der Puls braucht 1-3 min bis zum Plateau).
- Zweck/Bereich: UT2 / aerobe Grundlage mit Pulsobergrenze (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, hr-led
- Belegstatus: angepasst: Zone 2 als Obergrenze (Concept2 2025); Stufenlänge 5 min wegen Nachlauf des Pulses (Wolfson 2019 S. 5; Faster Masters, sekundär); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 39 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 2, nicht darüber. Deckel erreicht? Druck halten, nicht steigern (1/5) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 2, nicht darüber. Deckel erreicht? Druck halten, nicht steigern (2/5) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 2, nicht darüber. Deckel erreicht? Druck halten, nicht steigern (3/5) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 2, nicht darüber. Deckel erreicht? Druck halten, nicht steigern (4/5) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 2, nicht darüber. Deckel erreicht? Druck halten, nicht steigern (5/5) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Nachlauf kennenlernen: Wellen Zone 2 / Zone 1 (`puls-einstieg-nachlauf`)

- Erklärung: Dreimal 6 Minuten Zone 2 im Wechsel mit 5 Minuten Zone 1. Man lernt, dass der Puls 1-3 Minuten nachläuft und man nicht nachregeln soll. Lern-Einheit zum Nachlauf: Wer bei jeder Pulsänderung sofort Druck ändert, schaukelt sich auf. Die Labels sagen ausdrücklich, 2-3 min zu warten.
- Zweck/Bereich: UT2 / Puls-Steuerung lernen (Puls ca. 50-70 % HFmax, Pulszonen 1-2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, aerobic, beginner-friendly, hr-led
- Belegstatus: abgeleitet: Nachlauf des Pulses (Faster Masters 'heart rate lags effort', sekundär; Wolfson 2019 S. 5 'the heart needs some time to rev up'); Struktur selbst gewählt
- Quellen: Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source; Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 38 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 6:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2: gleichmässig anziehen, 2-3 min warten, bis der Puls steht (1/3) |
| work | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1: Druck weg, Puls sinkt verzögert, nicht nachregeln (1/2) |
| work | 6:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2: gleichmässig anziehen, 2-3 min warten, bis der Puls steht (2/3) |
| work | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1: Druck weg, Puls sinkt verzögert, nicht nachregeln (2/2) |
| work | 6:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2: gleichmässig anziehen, 2-3 min warten, bis der Puls steht (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Treppe für Einsteiger: Zone 2-3-2 (`puls-einstieg-treppe-2-3-2`)

- Erklärung: 8 Minuten Zone 2, 6 Minuten unteres Zone 3, wieder 8 Minuten Zone 2. Erste kurze Begegnung mit Zone 3. Einsteiger bleiben überwiegend in Zone 2; die 6-min-Stufe in Zone 3 ist die einzige Zone-3-Arbeit für Einsteiger in dieser Familie.
- Zweck/Bereich: UT2 mit kurzem UT1-Anteil (Puls ca. 60-80 % HFmax, Pulszonen 2-3)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: moderate, aerobic, pyramid, beginner-friendly, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); Stufenlängen ≥ 6 min wegen Nachlauf; Treppe selbst gewählt; Einsteiger nur kurz in Zone 3
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout)
- Dauer: ca. 32 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 unten: etwas mehr Druck, Puls steigt langsam ins untere Zone 3 |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zurück in Zone 2: Druck weg, Puls sinkt verzögert |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Regeneration 20 Minuten, Puls Zone 1 (`puls-einstieg-regeneration-20`)

- Erklärung: 20 Minuten ganz locker, der Puls bleibt in Zone 1. Tempo ist egal. Kurze aktive Erholung am Tag nach einer harten Einheit. Puls-Führung verhindert, dass aus 'locker' unbemerkt Training wird.
- Zweck/Bereich: Aktive Erholung / Regeneration (Puls ca. 50-60 % HFmax, Pulszone 1)
- Niveau: Einsteiger · Kategorie: Regeneration · Tags: easy, recovery, beginner-friendly, time-efficient, hr-led
- Belegstatus: angepasst: Zone 1 = 50-60 % HFmax, Erholung (Concept2 2025); aktive Erholung 10-20 min (Concept2 Art of Recovery); Puls statt Tempo
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace)
- Dauer: ca. 20 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 3:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: ganz locker, nur Arme und Körper, dann ganze Schläge |
| work | 14:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo egal. Puls steigt? Noch leichter, Schlagzahl tief |
| cooldown | 3:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Technik in Zone 2: 4 x 5 Minuten mit Fokus (`puls-einstieg-technik-30`)

- Erklärung: Vier Blöcke à 5 Minuten in Zone 2, jeder mit einem Technikfokus. Der Puls hält die Belastung niedrig, damit die Aufmerksamkeit bei der Technik bleibt. Technikblöcke mit Puls als Belastungsdeckel. Die Blöcke sind 5 min, damit sich der Puls setzt; der Fokus wechselt pro Block.
- Zweck/Bereich: Technik bei niedriger Belastung, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, technique, beginner-friendly, time-efficient, hr-led
- Belegstatus: angepasst: Technikfokus aus Concept2 Rowing Drills; Zone 2 (Concept2 2025); Struktur selbst gewählt
- Quellen: Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower
- Dauer: ca. 30 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2, Fokus Reihenfolge: Beine, dann Körper, dann Arme (1/4) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2, Fokus Vorrollen: langsam zurück, doppelt so lang wie der Durchzug (2/4) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2, Fokus gleicher Druck bei jedem Schlag (3/4) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 5:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2, alles zusammen, ruhig atmen (4/4) |
| cooldown | 3:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Schlagzahl steigt, Puls bleibt in Zone 2 (`puls-einstieg-schlagzahl-z2`)

- Erklärung: Vier Stufen à 6 Minuten mit steigender Schlagzahl (18 bis 26); der Puls bleibt in Zone 2. Je höher die Schlagzahl, desto leichter der Durchzug. Rhythmusübung: Man lernt, Schlagzahl und Druck zu trennen. Gleicher Puls bei höherer Schlagzahl heisst kürzerer, leichterer Durchzug.
- Zweck/Bereich: Rhythmus und Technik, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Technik & Rhythmus · Tags: easy, technique, rate-ladder, beginner-friendly, hr-led
- Belegstatus: angepasst: Schlagzahlbereiche nach Concept2 'Stroke Rate Explained'; Zone 2 (Concept2 2025); Kombination selbst gewählt. Schlagzahlfenster hier bewusst nur 2 spm breit (Technikziel)
- Quellen: Concept2 - Rowing Stroke Rate Explained; Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower
- Dauer: ca. 34 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 6:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 18-20: Druck so anpassen, dass der Puls bleibt (1/4) |
| work | 6:00 min | 20-22 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 20-22: Druck so anpassen, dass der Puls bleibt (2/4) |
| work | 6:00 min | 22-24 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 22-24: Druck so anpassen, dass der Puls bleibt (3/4) |
| work | 6:00 min | 24-26 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 24-26: Druck so anpassen, dass der Puls bleibt (4/4) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2, 50 Minuten in 3 Blöcken (`puls-einstieg-z2-50`)

- Erklärung: Dreimal 12 Minuten in Zone 2 mit je 2 Minuten Pause. Die längste Einsteiger-Einheit. Schritt zu längeren Grundlagen-Einheiten. Durch die Pausen bleibt der Puls in Zone 2, auch wenn die Muskeln ermüden.
- Zweck/Bereich: UT2 / aerobe Grundlage, Ausdauer aufbauen (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, beginner-friendly, hr-led
- Belegstatus: angepasst: Zone 2 = 60-70 % HFmax und 'über 30 Minuten haltbar' (Concept2 2025); Leistung nach Pulsband anpassen (Wolfson 2019, S. 5); Struktur selbst gewählt; kein Tempo vorgegeben (puls-geführt)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Human Kinetics - What is best practice for training intensity and duration distribution in endurance athletes? (Seiler), Int J Sports Physiol Perform 5(3), 276-291, doi:10.1123/ijspp.5.3.276 (abstract: ~80 % of sessions at low intensity)
- Dauer: ca. 50 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/3) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/3) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (3/3) |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Drift-Check Einsteiger: 2 x 15 Minuten Zone 2 am Stück (`puls-einstieg-drift-check-40`)

- Erklärung: 30 Minuten am Stück in Zone 2, in zwei Hälften. Am Ende das mittlere Tempo der beiden Hälften vergleichen: wird man bei gleichem Puls langsamer? Einsteiger-Version des Entkopplungstests. Auswertung: Tempo Hälfte 2 gegenüber Hälfte 1; ein Tempoverlust von mehr als etwa 5 % bei gleichem Puls zeigt, dass die aerobe Ausdauer bei dieser Dauer noch begrenzt ist (Faustregel aus der Praxis, keine validierte Grenze). Für Einsteiger ist die erste Hälfte noch stark vom Nachlauf geprägt; die ersten 3 min der Hälfte 1 nicht werten.
- Zweck/Bereich: UT2 / aerobe Ausdauer prüfen (Entkopplung) (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Test · Tags: easy, aerobic, benchmark, beginner-friendly, hr-led
- Belegstatus: abgeleitet: Entkopplung erste vs. zweite Hälfte einer gleichmässigen Einheit (Friel/TrainingPeaks, sekundär; < 5 % = gute aerobe Ausdauer); 'Durability' (Maunder et al. 2021); Pulsanstieg während Belastung (Achten & Jeukendrup 2003)
- Quellen: TrainingPeaks - Aerobic Endurance and Decoupling (J. Friel; Pa:HR first vs second half of a steady effort, < 5 % = good aerobic endurance); coaching site, secondary source; Springer Nature - The Importance of 'Durability' in the Physiological Profiling of Endurance Athletes (Maunder, Seiler, Mildenhall, Kilding & Plews), Sports Med 51(8), 1619-1628, doi:10.1007/s40279-021-01459-0 (abstract); Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 40 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hälfte 1: Zone 2 halten, Tempo frei, ruhig einpendeln |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hälfte 2: gleiche Zone 2, Tempo frei. Wird das Tempo langsamer? Das ist die Drift |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Progressiv im Puls: Zone 1, dann Zone 2 (`puls-einstieg-progressiv-z1-z2`)

- Erklärung: Drei Stufen à 8 Minuten: Zone 1, unteres Zone 2, oberes Zone 2. Die Belastung steigt nur über den Puls. Sanft steigernde Einsteiger-Einheit; Zone 2 wird in zwei Hälften geteilt (die App kennt nur ganze Zonen, die Unterteilung steht im Label).
- Zweck/Bereich: UT2 / aerobe Grundlage, sanft steigernd (Puls ca. 50-70 % HFmax, Pulszonen 1-2)
- Niveau: Einsteiger · Kategorie: Grundlage · Tags: easy, aerobic, progressive, beginner-friendly, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); progressive Stufen selbst gewählt (Unterteilung in unteres/oberes Zone 2 nur im Label)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source
- Dauer: ca. 34 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Stufe 1: Zone 1, ganz locker (1/3) |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Stufe 2: unteres Zone 2, Puls langsam steigen lassen (2/3) |
| work | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Stufe 3: oberes Zone 2, nicht in Zone 3 rutschen (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone-2-Referenz: 20 Minuten, Tempo notieren (`puls-einstieg-z2-referenz-30`)

- Erklärung: 20 Minuten in Zone 2 und am Ende das mittlere Tempo notieren. Alle 3-4 Wochen wiederholen: gleicher Puls, schnelleres Tempo zeigt Fortschritt. Einfacher Fortschrittstest ohne Ausbelastung. Vergleich nur unter ähnlichen Bedingungen (Raumtemperatur, Tageszeit, ausgeruht), weil der Puls davon abhängt.
- Zweck/Bereich: UT2 / aerober Fortschritt messen (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Einsteiger · Kategorie: Test · Tags: easy, aerobic, benchmark, beginner-friendly, time-efficient, hr-led
- Belegstatus: abgeleitet: Verhältnis Tempo zu Puls als Effizienzmass (Friel/TrainingPeaks, sekundär); Puls schwankt von Tag zu Tag leicht und mit Temperatur und Flüssigkeit (Achten & Jeukendrup 2003) – nur unter ähnlichen Bedingungen vergleichen
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); TrainingPeaks - Aerobic Endurance and Decoupling (J. Friel; Pa:HR first vs second half of a steady effort, < 5 % = good aerobic endurance); coaching site, secondary source; Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2)
- Dauer: ca. 30 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 20:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Am Ende mittleres Tempo merken |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Schlechte Tagesform: Puls halten, Tempo frei (30 Minuten) (`puls-tagesform-einstieg-30`)

- Erklärung: Für müde Tage oder nach schlechtem Schlaf: 18 Minuten im unteren Zone 2, das Tempo darf deutlich langsamer sein als sonst. Format für schlechte Tagesform. Wenn der Puls bei gewohntem Tempo höher liegt, ist das ein Zeichen von Ermüdung; die Einheit hält die innere Belastung niedrig, statt das Tempo zu erzwingen.
- Zweck/Bereich: Lockere Grundlage bei schlechter Tagesform (Puls ca. 50-70 % HFmax, Pulszonen 1-2)
- Niveau: Einsteiger · Kategorie: Regeneration · Tags: easy, recovery, beginner-friendly, time-efficient, hr-led
- Belegstatus: angepasst: Concept2 (2025): an müden Tagen ist der Puls bei gleichem Tempo höher; Konsequenz hier: Puls statt Tempo halten. Dauer selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2)
- Dauer: ca. 30 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker. Puls schon jetzt über Zone 2? Dann die ganze Einheit in Zone 1 |
| work | 18:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Unteres Zone 2 halten, Tempo frei. Langsamer als sonst ist heute richtig |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2, 60 Minuten (2 x 22) (`puls-z2-60-2x22`)

- Erklärung: Zwei Blöcke à 22 Minuten in Zone 2 mit 2 Minuten Pause, das Tempo ergibt sich aus dem Puls. Standard-Grundlage für Fortgeschrittene, puls-geführt. Unterschied zu `langdistanz-60min` (60 min am Stück, Tempovorgabe): Puls führt, zwei Blöcke.
- Zweck/Bereich: UT2 / aerobe Grundlage (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic, hr-led
- Belegstatus: angepasst: UT2 18-20 spm, 60-90 min in Blöcken von 20-30 min (Wolfson 2019 S. 5); Zone 2 (Concept2 2025); ~80 % der Einheiten locker (Seiler 2010); Puls statt Tempo
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Human Kinetics - What is best practice for training intensity and duration distribution in endurance athletes? (Seiler), Int J Sports Physiol Perform 5(3), 276-291, doi:10.1123/ijspp.5.3.276 (abstract: ~80 % of sessions at low intensity); Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks)
- Dauer: ca. 60 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 22:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/2) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 22:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/2) |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2, 75 Minuten (4 x 15) (`puls-z2-75-4x15`)

- Erklärung: Vier Blöcke à 15 Minuten in Zone 2 mit 1 Minute Pause. Gegen Ende das Tempo fallen lassen, wenn der Puls steigt. Lange Grundlage mit Trinkpausen. Bei langer Dauer steigt der Puls bei gleichem Tempo (Cardiac Drift); puls-geführt sinkt stattdessen das Tempo leicht.
- Zweck/Bereich: Lange aerobe Grundlage (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Langdistanz · Tags: easy, aerobic, hr-led
- Belegstatus: angepasst: Wolfson (2019) 60-90 min; Zone 2 (Concept2 2025); Pulsanstieg bei langer Belastung (Cardiac Drift, Montain & Coyle 1992); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks)
- Dauer: ca. 76 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (3/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (4/4) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2, 90 Minuten (3 x 24) (`puls-z2-90-3x24`)

- Erklärung: Drei Blöcke à 24 Minuten in Zone 2 mit 2 Minuten Trinkpause. 90-min-Grundlage für Fortgeschrittene, kürzere Blöcke als `langdistanz-ut2-90` (3 x 30, Leistung).
- Zweck/Bereich: Lange aerobe Grundlage, Fettstoffwechsel, Kapillarisierung (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Langdistanz · Tags: easy, aerobic, hr-led
- Belegstatus: angepasst: Wolfson (2019) 60-90 min in 20-30-min-Blöcken; Zone 1 im 5-Zonen-Modell 1-6 h haltbar (Seiler & Tønnessen 2009 Tab. 1); Zone 2 (Concept2 2025)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout); American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks)
- Dauer: ca. 91 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 24:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/3) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 24:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/3) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken (und essen) |
| work | 24:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Treppe Zone 2-3-2, 45 Minuten (`puls-treppe-2-3-2-45`)

- Erklärung: 10 Minuten Zone 2, 12 Minuten Zone 3, 10 Minuten Zone 2. Lange Stufen, damit der Puls jeweils ankommt. Puls-Treppe mit einer UT1-Stufe. Beim Wechsel 2→3 dauert es 2-3 min, bis der Puls oben ist; nicht überziehen.
- Zweck/Bereich: UT2 / UT1 (Puls ca. 60-80 % HFmax, Pulszonen 2-3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, pyramid, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); Stufen ≥ 10 min wegen Nachlauf; Treppe selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 45 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden |
| work | 12:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zurück in Zone 2: Druck weg, Puls sinkt verzögert |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### UT1 nach Puls: 2 x 20 Minuten Zone 3 (`puls-ut1-2x20`)

- Erklärung: Zwei Blöcke à 20 Minuten in Zone 3 mit 3 Minuten lockerem Rudern dazwischen. UT1-Einheit mit Puls-Führung. Unterschied zu `grundlage-ut1-3x15` (Tempovorgabe): zwei längere Blöcke, Puls führt.
- Zweck/Bereich: UT1 / obere Grundlage (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, hr-led
- Belegstatus: angepasst: UT1 = 70-80 % HFR (Wolfson 2019 S. 5) bzw. Zone 3 = 70-80 % HFmax (Concept2 2025); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks)
- Dauer: ca. 57 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (1/2) |
| rest | 3:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (2/2) |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Pulsdeckel-Intervalle 6 x 6 Minuten (Zone 3) (`puls-deckel-6x6-z3`)

- Erklärung: Sechs Blöcke à 6 Minuten bis an die Obergrenze von Zone 3, 2 Minuten locker dazwischen. Pulsdeckel-Intervall: Die Obergrenze von Zone 3 wird erst nach 2-3 min erreicht; wer früh nach Puls drückt, überzieht. 6 min ist kurz genug für Abwechslung, lang genug für Puls-Führung.
- Zweck/Bereich: UT1 / obere Grundlage mit Pulsobergrenze (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, hr-led
- Belegstatus: angepasst: Zone 3 als Deckel (Concept2 2025); Stufen 6 min wegen Nachlauf (die ersten 2-3 min nicht nachdrücken); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout)
- Dauer: ca. 59 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 3, nicht darüber. Erste 2 min nicht nachdrücken (1/6) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 3, nicht darüber. Erste 2 min nicht nachdrücken (2/6) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 3, nicht darüber. Erste 2 min nicht nachdrücken (3/6) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 3, nicht darüber. Erste 2 min nicht nachdrücken (4/6) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 3, nicht darüber. Erste 2 min nicht nachdrücken (5/6) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 6:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Bis an die Obergrenze Zone 3, nicht darüber. Erste 2 min nicht nachdrücken (6/6) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Entkopplungs-Test: 50 Minuten Zone 2 am Stück (`puls-entkopplung-2x25`)

- Erklärung: 50 Minuten am Stück in Zone 2, in zwei Hälften. Danach das Tempo der Hälften vergleichen: unter 5 % langsamer bei gleichem Puls heisst gute aerobe Ausdauer. Messung der aeroben Entkopplung: gleicher Puls, Tempo beobachten. Bedingungen gleich halten (Raumtemperatur, vorher trinken), sonst misst man Hitze und Flüssigkeit statt Ausdauer. Grenzwerte (5 %/10 %) sind Praxis-Faustregeln aus Radsport und Lauf.
- Zweck/Bereich: UT2 / aerobe Ausdauer und 'Durability' prüfen (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Test · Tags: easy, aerobic, benchmark, hr-led
- Belegstatus: abgeleitet: Entkopplung (Friel/TrainingPeaks, sekundär: < 5 % gut, 5-10 % begrenzt); Durability (Maunder et al. 2021); Drift durch Flüssigkeitsverlust (Montain & Coyle 1992). Rudern-spezifische Grenzwerte nicht gefunden
- Quellen: TrainingPeaks - Aerobic Endurance and Decoupling (J. Friel; Pa:HR first vs second half of a steady effort, < 5 % = good aerobic endurance); coaching site, secondary source; Springer Nature - The Importance of 'Durability' in the Physiological Profiling of Endurance Athletes (Maunder, Seiler, Mildenhall, Kilding & Plews), Sports Med 51(8), 1619-1628, doi:10.1007/s40279-021-01459-0 (abstract); American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2)
- Dauer: ca. 65 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 25:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hälfte 1: Zone 2 halten, Tempo frei |
| work | 25:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hälfte 2: gleiche Zone 2. Tempo sinkt? Notieren, nicht ausgleichen |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Drift-Check UT1: 2 x 15 Minuten Zone 3 am Stück (`puls-drift-check-z3-40`)

- Erklärung: 30 Minuten am Stück in Zone 3 in zwei Hälften; das Tempo der Hälften vergleichen. Kürzerer Drift-Check bei UT1. Bei höherer Intensität ist die Entkopplung grösser; nur mit eigenen früheren Werten vergleichen.
- Zweck/Bereich: UT1 / Ausdauer bei höherer Intensität prüfen (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Test · Tags: moderate, aerobic, benchmark, hr-led
- Belegstatus: abgeleitet: Entkopplung erste vs. zweite Hälfte (Friel/TrainingPeaks, sekundär); Zone 3 (Concept2 2025); Dauer selbst gewählt
- Quellen: TrainingPeaks - Aerobic Endurance and Decoupling (J. Friel; Pa:HR first vs second half of a steady effort, < 5 % = good aerobic endurance); coaching site, secondary source; Springer Nature - The Importance of 'Durability' in the Physiological Profiling of Endurance Athletes (Maunder, Seiler, Mildenhall, Kilding & Plews), Sports Med 51(8), 1619-1628, doi:10.1007/s40279-021-01459-0 (abstract); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 43 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 15:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Hälfte 1: Zone 3 halten, Tempo frei |
| work | 15:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Hälfte 2: gleiche Zone 3. Tempo sinkt? Notieren |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Hitze: Zone 2 halten, Tempo frei (3 x 13) (`puls-hitze-z2-50`)

- Erklärung: Für warme Räume oder Sommertage: dreimal 13 Minuten in Zone 2 mit Trinkpausen. Das Tempo darf sinken, der Puls nicht steigen. In der Wärme steigt der Puls bei gleichem Tempo stärker (Cardiac Drift mit Flüssigkeitsverlust). Tempo halten hiesse, unbemerkt in Zone 3 zu trainieren; deshalb hier Puls halten.
- Zweck/Bereich: UT2 bei Wärme (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: easy, aerobic, hr-led
- Belegstatus: abgeleitet: Pulsanstieg und Abnahme des Schlagvolumens mit Flüssigkeitsverlust und Wärme (Montain & Coyle 1992; González-Alonso et al. 1997, Radsport); Konsequenz Puls statt Tempo selbst abgeleitet
- Quellen: American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); American Physiological Society - Dehydration markedly impairs cardiovascular function in hyperthermic endurance athletes during exercise (González-Alonso, Mora-Rodríguez, Below & Coyle), J Appl Physiol 82(4), 1229-1236, doi:10.1152/jappl.1997.82.4.1229 (abstract); Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 53 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 13:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (1/3) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken, Ventilator an |
| work | 13:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (2/3) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken, Ventilator an |
| work | 13:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Aktive Erholung 35 Minuten, Zone 1 (`puls-aktive-erholung-35`)

- Erklärung: Dreimal 9 Minuten in Zone 1, kurz stehen dazwischen. Für den Tag nach einer harten Einheit. Regeneration für Fortgeschrittene. Puls-Führung verhindert, dass die Erholung zu hart wird.
- Zweck/Bereich: Aktive Erholung / Regeneration (Puls ca. 50-60 % HFmax, Pulszone 1)
- Niveau: Fortgeschritten · Kategorie: Regeneration · Tags: easy, recovery, hr-led
- Belegstatus: angepasst: Zone 1 Erholung (Concept2 2025); aktive Erholung (Concept2 Art of Recovery: 10-20 min, hier länger für Fortgeschrittene)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace)
- Dauer: ca. 35 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 3:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 9:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo egal. Puls steigt? Noch leichter (1/3) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 9:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo egal. Puls steigt? Noch leichter (2/3) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 9:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo egal. Puls steigt? Noch leichter (3/3) |
| cooldown | 3:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Erholung mit Technik: 4 x 8 Minuten Zone 1 (`puls-erholung-technik-40`)

- Erklärung: Vier Blöcke à 8 Minuten in Zone 1, jeder mit einem Technikfokus. Erholung und Technik verbinden: In Zone 1 bleibt Kopf frei für saubere Bewegungen.
- Zweck/Bereich: Aktive Erholung mit Technikarbeit (Puls ca. 50-60 % HFmax, Pulszone 1)
- Niveau: Fortgeschritten · Kategorie: Regeneration · Tags: easy, recovery, technique, hr-led
- Belegstatus: angepasst: Technikfokus aus Concept2 Rowing Drills; Zone 1 (Concept2 2025); Struktur selbst gewählt
- Quellen: Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Concept2 - The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 42 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1, Fokus Beine: kräftig wegschieben, Arme lang (1/4) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1, Fokus Vorrollen: Hände, Körper, dann Rollsitz (2/4) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1, Fokus Rhythmus: Durchzug 1, Vorrollen 3 (3/4) |
| rest | 1:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1, ganz ruhig, ausrudern im Kopf (4/4) |
| cooldown | 3:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Gleicher Puls, andere Schlagzahl: 18 / 24 im Wechsel (`puls-technik-r18-24-wechsel`)

- Erklärung: Sechs Blöcke à 6 Minuten in Zone 2, abwechselnd Schlagzahl 18-20 (kräftiger Durchzug) und 24-26 (leichter Durchzug). Unterschied zu `grundlage-frequenzwechsel-22-26` (Tempo vorgegeben): Hier ist der Puls fest, Druck pro Schlag passt man an.
- Zweck/Bereich: Rhythmus und Technik, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Technik & Rhythmus · Tags: easy, technique, hr-led
- Belegstatus: angepasst: Schlagzahlbereiche nach Concept2 'Stroke Rate Explained' und 'Low Stroke Rates'; Zone 2 (Concept2 2025); Wechsel selbst gewählt
- Quellen: Concept2 - Rowing Stroke Rate Explained; Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 50 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 6:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 18-20: lang und kräftig durchziehen (1/6) |
| work | 6:00 min | 24-26 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 24-26: leichter durchziehen, Puls bleibt (2/6) |
| work | 6:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 18-20: lang und kräftig durchziehen (3/6) |
| work | 6:00 min | 24-26 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 24-26: leichter durchziehen, Puls bleibt (4/6) |
| work | 6:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 18-20: lang und kräftig durchziehen (5/6) |
| work | 6:00 min | 24-26 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 24-26: leichter durchziehen, Puls bleibt (6/6) |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Ratio in Zone 2: 3 x 12 Minuten (`puls-technik-ratio-z2`)

- Erklärung: Drei Blöcke à 12 Minuten in Zone 2 bei Schlagzahl 18-20 mit Fokus auf Verhältnis Durchzug zu Vorrollen. Technikeinheit mit Puls-Deckel. Unterschied zu `technik-ratio-1-3` (Einsteiger, Tempo): länger, Puls führt.
- Zweck/Bereich: Technik und Rhythmus, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Fortgeschritten · Kategorie: Technik & Rhythmus · Tags: easy, technique, hr-led
- Belegstatus: angepasst: Rhythmus 1:3 aus Concept2 Rowing Drills; niedrige Schlagzahl (Concept2 Low Stroke Rates); Zone 2 (Concept2 2025)
- Quellen: Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 51 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 12:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Ratio 1:2: Durchzug zügig, Vorrollen doppelt so lang (1/3) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 12:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Ratio 1:3: Vorrollen noch ruhiger (2/3) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 12:00 min | 18-20 | 2 | Puls (Tempo frei) | - | Zone 2, Ratio frei: das ruhigste Vorrollen halten (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Wechsel Zone 2 / Zone 3, 60 Minuten (`puls-wechsel-z2-z3-60`)

- Erklärung: Fünf Stufen à 10 Minuten am Stück: Zone 2, 3, 2, 3, 2. Längere Puls-Treppe mit zwei UT1-Stufen. Beim Wechsel abwärts sinkt der Puls verzögert; nicht abrupt bremsen.
- Zweck/Bereich: UT2 / UT1 (Puls ca. 60-80 % HFmax, Pulszonen 2-3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); 10-min-Stufen wegen Nachlauf; Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 63 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/3) |
| work | 10:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (1/2) |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/3) |
| work | 10:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (2/2) |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Pyramide Zone 1-2-3-2-1 (`puls-pyramide-1-2-3-2-1`)

- Erklärung: Fünf Stufen am Stück: 8 Minuten Zone 1, 10 Minuten Zone 2, 10 Minuten Zone 3, 10 Minuten Zone 2, 8 Minuten Zone 1. Puls-Pyramide mit langen Stufen. Zeit-Pyramiden mit Tempo gibt es schon (`pyramide-1-2-3-4-3-2-1`); hier sind die Stufen Pulszonen.
- Zweck/Bereich: UT2 / UT1, Pyramide (Puls ca. 50-80 % HFmax, Pulszonen 1-3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, pyramid, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); Stufen ≥ 8 min wegen Nachlauf; Pyramide selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 55 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo frei. Puls steigt? Noch leichter werden |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden |
| work | 10:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2: Druck weg, Puls sinkt verzögert |
| work | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1: ganz locker, Puls sinken lassen |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Progressiv im Puls, 70 Minuten (`puls-progressiv-70`)

- Erklärung: Drei Stufen à 20 Minuten am Stück: unteres Zone 2, oberes Zone 2, Zone 3. Lange progressive Einheit; die UT1-Stufe kommt bei Vorermüdung (Durability).
- Zweck/Bereich: Lange aerobe Ausdauer, UT2 bis UT1 (Puls ca. 60-80 % HFmax, Pulszonen 2-3)
- Niveau: Fortgeschritten · Kategorie: Langdistanz · Tags: moderate, aerobic, progressive, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025) und Halbmarathon-Plan; Stufen selbst gewählt; Unterteilung von Zone 2 nur im Label
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Springer Nature - The Importance of 'Durability' in the Physiological Profiling of Endurance Athletes (Maunder, Seiler, Mildenhall, Kilding & Plews), Sports Med 51(8), 1619-1628, doi:10.1007/s40279-021-01459-0 (abstract)
- Dauer: ca. 73 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 20:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Stufe 1: unteres Zone 2 (1/3) |
| work | 20:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Stufe 2: oberes Zone 2 (2/3) |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Stufe 3: Zone 3, mit müden Beinen sauber bleiben (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Treppe aufwärts: Zone 1-2-3, 45 Minuten (`puls-treppe-1-2-3-45`)

- Erklärung: 10 Minuten Zone 1, 12 Minuten Zone 2, 12 Minuten Zone 3 am Stück. Kurze steigernde Einheit für Tage mit wenig Zeit.
- Zweck/Bereich: UT2 / UT1, steigernd (Puls ca. 50-80 % HFmax, Pulszonen 1-3)
- Niveau: Fortgeschritten · Kategorie: Grundlage · Tags: moderate, aerobic, progressive, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); Stufen selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source
- Dauer: ca. 45 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 10:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo frei. Puls steigt? Noch leichter werden (1/3) |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/3) |
| work | 12:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (3/3) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Kraftausdauer Schlagzahl 16-18 in Zone 3 (`puls-kraft-r16-z3`)

- Erklärung: Vier Blöcke à 8 Minuten bei Schlagzahl 16-18 mit kräftigem, langem Durchzug; der Puls bleibt in Zone 3. Kraftausdauer mit Puls als Deckel: Bei sehr tiefer Schlagzahl steigt der Puls langsam, die Muskeln arbeiten trotzdem; der Deckel verhindert, dass es eine Schwelleneinheit wird.
- Zweck/Bereich: Kraftausdauer und Durchzug, UT1 (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Fortgeschritten · Kategorie: Technik & Rhythmus · Tags: moderate, technique, power, rate-cap, hr-led
- Belegstatus: angepasst: niedrige Schlagzahl mit hohem Druck (Concept2 Low Stroke Rates; Wolfson 2019: Power-Einheiten bei 20 spm); Zone 3 (Concept2 2025); Schlagzahlfenster bewusst eng (Kraftziel)
- Quellen: Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 52 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 8:00 min | 16-18 | 3 | Puls (Tempo frei) | - | Zone 3, Schlagzahl 16-18: lang und kräftig. Puls über Zone 3? Weniger Druck (1/4) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 16-18 | 3 | Puls (Tempo frei) | - | Zone 3, Schlagzahl 16-18: lang und kräftig. Puls über Zone 3? Weniger Druck (2/4) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 16-18 | 3 | Puls (Tempo frei) | - | Zone 3, Schlagzahl 16-18: lang und kräftig. Puls über Zone 3? Weniger Druck (3/4) |
| rest | 2:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 8:00 min | 16-18 | 3 | Puls (Tempo frei) | - | Zone 3, Schlagzahl 16-18: lang und kräftig. Puls über Zone 3? Weniger Druck (4/4) |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Lange Grundlage 90 Minuten, davon 76 am Stück (`puls-z2-90-76-am-stueck`)

- Erklärung: 76 Minuten ohne Pause in Zone 2; wenn der Puls gegen Ende steigt, wird man langsamer. 90-min-Einheit am Stück; das Gegenstück zu den Block-Varianten.
- Zweck/Bereich: Lange aerobe Grundlage (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: easy, aerobic, hr-led
- Belegstatus: angepasst: Zone 1 (Seiler 5-Zonen) 1-6 h haltbar (Seiler & Tønnessen 2009 Tab. 1); Zone 2 (Concept2 2025); Drift bei langer Dauer (Montain & Coyle 1992)
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout); Human Kinetics - What is best practice for training intensity and duration distribution in endurance athletes? (Seiler), Int J Sports Physiol Perform 5(3), 276-291, doi:10.1123/ijspp.5.3.276 (abstract: ~80 % of sessions at low intensity); American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks)
- Dauer: ca. 90 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 76:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Ab der zweiten Hälfte: Puls steigt? Leichter werden, Tempo sinken lassen |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Entkopplungs-Test lang: 2 x 30 Minuten Zone 2 am Stück (`puls-entkopplung-2x30`)

- Erklärung: 60 Minuten am Stück in Zone 2, in zwei Hälften. Tempo der Hälften vergleichen. Längere Version des Entkopplungstests für Leistungsruderer; vor dem Test trinken, gleicher Raum und Tageszeit.
- Zweck/Bereich: UT2 / aerobe Ausdauer und Durability prüfen (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Test · Tags: easy, aerobic, benchmark, hr-led
- Belegstatus: abgeleitet: Entkopplung (Friel/TrainingPeaks, sekundär; Radsport 2-4 h, Lauf 1-2 h, Rudern nicht genannt); Durability (Maunder et al. 2021)
- Quellen: TrainingPeaks - Aerobic Endurance and Decoupling (J. Friel; Pa:HR first vs second half of a steady effort, < 5 % = good aerobic endurance); coaching site, secondary source; Springer Nature - The Importance of 'Durability' in the Physiological Profiling of Endurance Athletes (Maunder, Seiler, Mildenhall, Kilding & Plews), Sports Med 51(8), 1619-1628, doi:10.1007/s40279-021-01459-0 (abstract); American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2)
- Dauer: ca. 75 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 30:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hälfte 1: Zone 2 halten, Tempo frei |
| work | 30:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hälfte 2: gleiche Zone 2. Tempo sinkt? Notieren, nicht ausgleichen |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Schwelle nach Puls: 4 x 10 Minuten Zone 4 (`puls-schwelle-4x10-z4`)

- Erklärung: Vier Blöcke à 10 Minuten in Zone 4 mit 4 Minuten lockerer Pause. Die ersten 2-3 Minuten jedes Blocks nicht nach dem Puls drücken. Schwelleneinheit mit langen Stufen. Mit Puls-Führung bleibt die Schwelle auch bei Ermüdung echte Schwelle; der Fehler wäre, in den ersten Minuten bis zum Zielpuls zu drücken (dann liegt man am Ende darüber).
- Zweck/Bereich: AT / Schwelle (Puls ca. 80-90 % HFmax, Pulszone 4)
- Niveau: Leistung · Kategorie: Schwelle · Tags: hard, threshold, hr-led
- Belegstatus: angepasst: Zone 4 = 80-90 % HFmax, Schwelle (Concept2 2025); Zone 3 im Seiler-5-Zonen-Modell 50-90 min haltbar (Tab. 1); Nachlauf (Faster Masters, sekundär); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout); Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 72 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 10:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Zone 4 halten, Tempo frei. Erste 2-3 min nach Gefühl, dann nach Puls (1/4) |
| rest | 4:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 10:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Zone 4 halten, Tempo frei. Erste 2-3 min nach Gefühl, dann nach Puls (2/4) |
| rest | 4:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 10:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Zone 4 halten, Tempo frei. Erste 2-3 min nach Gefühl, dann nach Puls (3/4) |
| rest | 4:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 10:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Zone 4 halten, Tempo frei. Erste 2-3 min nach Gefühl, dann nach Puls (4/4) |
| cooldown | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Puls-Pyramide Zone 2-3-4-3-2 (`puls-pyramide-2-3-4-3-2`)

- Erklärung: Am Stück: 10 Minuten Zone 2, 10 Minuten Zone 3, 8 Minuten Zone 4, 8 Minuten Zone 3, 10 Minuten Zone 2. Puls-Pyramide mit einer Schwellenstufe. Zone 4 nur 8 min, eingebettet zwischen UT1-Stufen.
- Zweck/Bereich: UT2 bis AT, Pyramide (Puls ca. 60-90 % HFmax, Pulszonen 2-4)
- Niveau: Fortgeschritten (bis 29.11.2026 Leistung) · Kategorie: Schwelle · Tags: hard, threshold, pyramid, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); Stufen ≥ 8 min wegen Nachlauf; Pyramide selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 60 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden |
| work | 10:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen |
| work | 8:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Zone 4 halten, Tempo frei. Die ersten 2-3 min nicht nachdrücken, Puls läuft nach |
| work | 8:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3: etwas Druck weg, Puls sinkt verzögert |
| work | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2: locker ausrollen, Tempo frei |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Schwelle nach Puls: 2 x 20 Minuten unteres Zone 4 (`puls-schwelle-2x20-z4`)

- Erklärung: Zwei Blöcke à 20 Minuten im unteren Zone 4 mit 6 Minuten lockerer Pause. Lange Schwellenblöcke. Auch bei Schwelle steigt der Puls über 20 min (Drift); puls-geführt sinkt das Tempo leicht. Unterschied zu `schwelle-2x20-r22` (Tempo, Schlagzahl 22).
- Zweck/Bereich: AT / Schwelle, lange Stufen (Puls ca. 80-90 % HFmax, Pulszone 4)
- Niveau: Leistung · Kategorie: Schwelle · Tags: hard, threshold, hr-led
- Belegstatus: angepasst: Zone 4 (Concept2 2025); lange Schwellenblöcke; Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout)
- Dauer: ca. 66 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 20:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Unteres Zone 4 halten, Tempo frei. Puls steigt gegen Ende? Leichter werden (1/2) |
| rest | 6:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 20:00 min | 22-26 | 4 | Puls (Tempo frei) | - | Unteres Zone 4 halten, Tempo frei. Puls steigt gegen Ende? Leichter werden (2/2) |
| cooldown | 8:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### UT1 nach Puls: 3 x 20 Minuten Zone 3 (`puls-ut1-3x20`)

- Erklärung: Drei Blöcke à 20 Minuten in Zone 3 mit 3 Minuten lockerem Rudern. UT1-Umfangseinheit für Leistungsruderer.
- Zweck/Bereich: UT1 / obere Grundlage, Umfang (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Leistung · Kategorie: Grundlage · Tags: moderate, aerobic, hr-led
- Belegstatus: angepasst: UT1 70-80 % (Wolfson 2019 S. 5; Concept2 2025); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks)
- Dauer: ca. 80 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (1/3) |
| rest | 3:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (2/3) |
| rest | 3:00 min | - | 1 | - | aktiv | Pause: locker weiterrudern, Puls sinken lassen |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen (3/3) |
| cooldown | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Hitze lang: 5 x 12 Minuten Zone 2 (`puls-hitze-lang-80`)

- Erklärung: Fünf Blöcke à 12 Minuten in Zone 2 mit 2 Minuten Trinkpause. Das Tempo darf von Block zu Block sinken. Lange Hitze-Variante mit häufigen Trinkpausen; Montain & Coyle zeigen, dass der Pulsanstieg proportional zum Flüssigkeitsverlust ist.
- Zweck/Bereich: Lange Grundlage bei Wärme (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: easy, aerobic, hr-led
- Belegstatus: abgeleitet: Drift mit Flüssigkeitsverlust und Wärme (Montain & Coyle 1992; González-Alonso et al. 1997); Puls statt Tempo selbst abgeleitet
- Quellen: American Physiological Society - Influence of graded dehydration on hyperthermia and cardiovascular drift during exercise (Montain & Coyle), J Appl Physiol 73(4), 1340-1350, doi:10.1152/jappl.1992.73.4.1340 (abstract: HR rise graded with dehydration, 2 h at 62-67 % VO2max, 33 °C); American Physiological Society - Dehydration markedly impairs cardiovascular function in hyperthermic endurance athletes during exercise (González-Alonso, Mora-Rodríguez, Below & Coyle), J Appl Physiol 82(4), 1229-1236, doi:10.1152/jappl.1997.82.4.1229 (abstract); Springer Nature - Heart rate monitoring: applications and limitations (Achten & Jeukendrup), Sports Med 33(7), 517-538, doi:10.2165/00007256-200333070-00004 (abstract: small day-to-day variability, steady HR increase during exercise, dehydration and ambient temperature affect HR-VO2); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 79 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (1/5) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken, Ventilator an |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (2/5) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken, Ventilator an |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (3/5) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken, Ventilator an |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (4/5) |
| rest | 2:00 min | - | 1 | - | stehen | Pause: stehen, trinken, Ventilator an |
| work | 12:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Hitze: Zone 2 halten, Tempo darf sinken. Puls steigt? Leichter werden (5/5) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Regeneration 45 Minuten, Zone 1 (`puls-regeneration-45`)

- Erklärung: Zweimal 17 Minuten in Zone 1 bei niedriger Schlagzahl, kurz stehen dazwischen. Längere Erholungseinheit für Leistungsruderer mit hohem Umfang.
- Zweck/Bereich: Aktive Erholung bei hohem Trainingsumfang (Puls ca. 50-60 % HFmax, Pulszone 1)
- Niveau: Leistung · Kategorie: Regeneration · Tags: easy, recovery, hr-led
- Belegstatus: angepasst: Zone 1 (Concept2 2025); aktive Erholung (Concept2 Art of Recovery); Dauer für Leistungsruderer verlängert
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - The Art of Recovery: Part I (active recovery 10-20 min, start 40+ s/500 m slower than 2k pace); Human Kinetics - What is best practice for training intensity and duration distribution in endurance athletes? (Seiler), Int J Sports Physiol Perform 5(3), 276-291, doi:10.1123/ijspp.5.3.276 (abstract: ~80 % of sessions at low intensity)
- Dauer: ca. 45 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Einrudern: locker, Puls in Zone 1, am Ende kurz Zone 2 antasten |
| work | 17:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo egal. Schlagzahl tief, Puls ruhig (1/2) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 17:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Zone 1 halten, Tempo egal. Schlagzahl tief, Puls ruhig (2/2) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Technik in Zone 2: 5 x 10 Minuten mit Fokus (`puls-technik-z2-60`)

- Erklärung: Fünf Blöcke à 10 Minuten am Stück in Zone 2, jeder mit eigenem Technikfokus und eigener Schlagzahl. Längere Technikeinheit; Schlagzahlfenster bewusst eng, Puls als Belastungsdeckel.
- Zweck/Bereich: Technik und Rhythmus, UT2 (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Technik & Rhythmus · Tags: easy, technique, hr-led
- Belegstatus: angepasst: Technikfokus aus Concept2 Rowing Drills und Stroke Rate Explained; Zone 2 (Concept2 2025); Struktur selbst gewählt
- Quellen: Concept2 - Rowing Drills (arms and body, pauses, counting rhythm 1:3, legs only); Concept2 - Rowing Stroke Rate Explained; Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 60 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 10:00 min | 18-19 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 18: Beine kräftig, Arme lang (1/5) |
| work | 10:00 min | 20-21 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 20: Ratio 1:3 (2/5) |
| work | 10:00 min | 22-23 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 22: schneller Griff, ruhiges Vorrollen (3/5) |
| work | 10:00 min | 20-21 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 20: gleicher Druck jeden Schlag (4/5) |
| work | 10:00 min | 18-19 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl 18: alles zusammen (5/5) |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Langdistanz-Treppe Zone 2-3-2, 90 Minuten (`puls-langdistanz-treppe-90`)

- Erklärung: Am Stück: 30 Minuten Zone 2, 20 Minuten Zone 3, 25 Minuten Zone 2. Lange Treppe: Der UT1-Block in der Mitte, danach zeigt der Puls in Zone 2, wie viel Ermüdung entstanden ist.
- Zweck/Bereich: Lange Ausdauer, UT2 mit UT1-Block (Puls ca. 60-80 % HFmax, Pulszonen 2-3)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: moderate, aerobic, pyramid, hr-led
- Belegstatus: angepasst: UT2/UT1 aus Concept2 Halbmarathon- und Marathonplan; Zonen nach Concept2 (2025); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Springer Nature - The Importance of 'Durability' in the Physiological Profiling of Endurance Athletes (Maunder, Seiler, Mildenhall, Kilding & Plews), Sports Med 51(8), 1619-1628, doi:10.1007/s40279-021-01459-0 (abstract)
- Dauer: ca. 90 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 10:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 30:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden |
| work | 20:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls über Zone 3? Druck wegnehmen |
| work | 25:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2: zurück, Tempo frei, Puls sinkt verzögert |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Langdistanz mit Zone-3-Einschüben: 3 x (15 + 5) + 15 (`puls-wechsel-15-5-langdistanz`)

- Erklärung: 75 Minuten am Stück: dreimal 15 Minuten Zone 2 und 5 Minuten Zone 3, dann 15 Minuten Zone 2. Lange Einheit mit kurzen UT1-Einschüben. 5 min ist die untere Grenze: Davon ist der Puls etwa 2-3 min wirklich in Zone 3.
- Zweck/Bereich: Lange Ausdauer, UT2 mit UT1-Einschüben (Puls ca. 60-80 % HFmax, Pulszonen 2-3)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: moderate, aerobic, hr-led
- Belegstatus: angepasst: Zonen nach Concept2 (2025); Zone-3-Einschübe 5 min (kürzeste sinnvolle Puls-Stufe); Struktur selbst gewählt
- Quellen: Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Concept2 - Marathon Row Training Plan (pace and heart rate guide, 16 weeks); Faster Masters Rowing - UT2, Threshold and VO2max Explained (Masters Rowing Training Basics; 'heart rate lags effort, especially in short intervals'); coaching site, secondary source
- Dauer: ca. 88 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (1/4) |
| work | 5:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3: Druck etwas erhöhen, Puls steigt erst nach 1-2 min (1/3) |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (2/4) |
| work | 5:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3: Druck etwas erhöhen, Puls steigt erst nach 1-2 min (2/3) |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (3/4) |
| work | 5:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3: Druck etwas erhöhen, Puls steigt erst nach 1-2 min (3/3) |
| work | 15:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Zone 2 halten, Tempo frei. Puls steigt langsam? Leichter werden (4/4) |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 3, 50 Minuten am Stück (`puls-z3-50-am-stueck`)

- Erklärung: 50 Minuten ohne Pause in Zone 3; Vorbereitung auf Halbmarathon-Tempo. Lange UT1-Einheit am Stück. Unterschied zu `langdistanz-hmp-50` (Tempovorgabe HM-Tempo): Puls führt, Tempo sinkt bei Drift.
- Zweck/Bereich: UT1 / Halbmarathon-Bereich (Puls ca. 70-80 % HFmax, Pulszone 3)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: moderate, aerobic, hr-led
- Belegstatus: angepasst: Concept2 Halbmarathon-Plan (HM-Tempo 75-85 % HFmax); Zone 3 (Concept2 2025); Dauer selbst gewählt
- Quellen: Concept2 - Half Marathon Row Training Plan (pace and heart rate guide, 10 weeks); Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace); Sportscience (sportsci.org) - Intervals, Thresholds, and Long Slow Distance: the Role of Intensity and Duration in Endurance Training (Seiler & Tønnessen), Sportscience 13, 32-53, PDF p. 5 (Table 1, five-zone HR scale) and p. 10 (HR time-in-zone vs session goal; intervals rated by peak HR per bout)
- Dauer: ca. 63 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 8:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 50:00 min | 20-24 | 3 | Puls (Tempo frei) | - | Zone 3 halten, Tempo frei. Puls steigt in der zweiten Hälfte? Leichter werden |
| cooldown | 5:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

### Zone 2 mit Schlagzahl-Deckel 20: 4 x 18 Minuten (`puls-langdistanz-rate-cap-r20`)

- Erklärung: Vier Blöcke à 18 Minuten in Zone 2 bei höchstens Schlagzahl 20, 1 Minute Pause. Lange Grundlage mit Schlagzahl-Deckel. Unterschied zu `grundlage-rate-cap-r18` (30 min, Tempo): lang, Puls führt.
- Zweck/Bereich: Lange aerobe Grundlage mit niedriger Schlagzahl (Puls ca. 60-70 % HFmax, Pulszone 2)
- Niveau: Leistung · Kategorie: Langdistanz · Tags: easy, aerobic, rate-cap, hr-led
- Belegstatus: angepasst: UT2 18-20 spm (Wolfson 2019 S. 5); Low Stroke Rates (Concept2); Zone 2 (Concept2 2025); Struktur selbst gewählt
- Quellen: Wolfson College Boat Club, University of Cambridge - Erging (Wolfson College Boat Club training guide), section 1.5, PDF p. 5 (UT2/UT1/AT/TR/AN by heart-rate reserve; steady state 18-20 spm, 60-90 min in 20-30 min blocks; 'check that you are within the correct HR band, and adjust your power accordingly'); club guide, secondary source; Concept2 - Low Stroke Rates: Rowing Faster by Going Slower; Concept2 - Heart Rate Training with Your Concept2 Erg (zones 1-5 = 50-60/60-70/70-80/80-90/90-100 % HRmax; zone 2 'over 30 minutes'; fatigued days: HR higher at a given pace)
- Dauer: ca. 85 min

| Typ | Dauer | spm | Pulszone | Führung | Pause | Beschreibung |
|---|---|---|---|---|---|---|
| warmup | 6:00 min | 18-22 | 2 | Puls (Tempo frei) | - | Einrudern: locker steigern bis Zone 2, Puls darf sich setzen |
| work | 18:00 min | 17-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl höchstens 20. Puls zu tief? Mehr Druck, nicht mehr Schlagzahl (1/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 18:00 min | 17-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl höchstens 20. Puls zu tief? Mehr Druck, nicht mehr Schlagzahl (2/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 18:00 min | 17-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl höchstens 20. Puls zu tief? Mehr Druck, nicht mehr Schlagzahl (3/4) |
| rest | 1:00 min | - | 1 | - | stehen | Pause: stehen, trinken |
| work | 18:00 min | 17-20 | 2 | Puls (Tempo frei) | - | Zone 2, Schlagzahl höchstens 20. Puls zu tief? Mehr Druck, nicht mehr Schlagzahl (4/4) |
| cooldown | 4:00 min | 16-20 | 1 | Puls (Tempo frei) | - | Ausrudern: ganz locker, Puls sinkt in Zone 1 |

## Sportmedizinische Prüfung (29.11.2026)

Alle 45 Programme wurden wie von einer Sportärztin bzw. einem Trainingswissenschaftler geprüft: Belastung je Niveau, Umfang in harten Zonen, Einrudern vor Zone 4, Ausrudern, Pulsnachlauf und Cardiac Drift, Risiken für Untrainierte, Masters und bei Hitze.

**Massstäbe und Belege**
- ACSM Position Stand (Garber et al. 2011, MSSE 43:1334-1359, doi:10.1249/MSS.0b013e318213fefb): mässige Intensität ≥ 30 min an ≥ 5 Tagen bzw. intensive ≥ 20 min an ≥ 3 Tagen; Nutzen überwiegt das Risiko bei den meisten Erwachsenen.
- ACSM Preparticipation Screening (Riebe et al. 2015, MSSE, doi:10.1249/MSS.0000000000000664): Risiko hängt ab von aktueller Aktivität, Symptomen/bekannter Herz-, Stoffwechsel- oder Nierenerkrankung und gewünschter Intensität. Leichte bis mässige Belastung (Zone 1-2) ist für Inaktive ohne Symptome ohne ärztliche Abklärung vertretbar; intensive Belastung erst nach Gewöhnung bzw. Abklärung.
- ACSM Position Stand Ältere (Chodzko-Zajko et al. 2009, MSSE 41:1510-1530, doi:10.1249/MSS.0b013e3181a0c95c): Intensität relativ zur eigenen Fitness, mässig = 5-6, intensiv = 7-8 auf der 0-10-Skala (geprüft nur über die ACSM-Übersetzung, Volltext nicht gelesen).
- Seiler et al. 2013 (Scand J Med Sci Sports 23:74-83, doi:10.1111/j.1600-0838.2011.01351.x, Abstract gelesen): 4 x 8 min bei ca. 90 % HFpeak (32 min Belastung) brachte grössere Anpassungen als 4 x 4 min bei ca. 94 % und 4 x 16 min bei ca. 88 %. Das stützt Schwellenblöcke von 8-20 min und 30-40 min Gesamtzeit in Zone 4 für Geübte.
- Hitze: ACSM Expert Consensus Exertional Heat Illness (Roberts et al. 2021, Curr Sports Med Rep 20:470-484, doi:10.1249/JSR.0000000000000878): Gewöhnung an Hitze, Warnzeichen erkennen, sofort abbrechen und kühlen (Literaturangaben über Crossref geprüft; die Dauer der Hitzegewöhnung von etwa 10-14 Tagen ist gängiger Lehrbuchstand, nicht am Volltext geprüft).
- Medikamente: Betablocker senken Ruhe- und Belastungspuls; ACSM empfiehlt dann die Steuerung nach Anstrengungsempfinden statt nach Puls (ACSM's Guidelines for Exercise Testing and Prescription, 11. Aufl. 2021, Buch nicht eingesehen, allgemeiner Lehrbuchstand).
- Zotero (`timeout 90 zrag search`) lief erneut in den Timeout; kein Zotero-Beleg.
- Fundus (Projekt `rowcoach`, alle `unverified`): study:1091 (Seiler et al. 2013, bestand schon; study:1094 ist eine versehentliche Dublette davon), fact:2475 (ACSM-Screening 2015), fact:2476 (ACSM 2011), fact:2477 (ACSM Hitze 2021).

**Ergebnis: insgesamt passend.** Einsteiger bleiben in Zone 1-2 (einmal 6 min Zone 3), längste Einsteiger-Einheit 50 min mit 36 min Zone 2 (deckt sich mit ACSM ≥ 30 min mässig). Zone 4 nur bei Fortgeschritten/Leistung, jeweils nach ≥ 12 min Einrudern bzw. nach 28 min Aufbau über Zone 2 und 3. Alle Programme haben Ausrudern (4-8 min). Stufen sind ≥ 5 min, in Zone 3-4 ≥ 8 min; die Labels sagen bei jeder Stufe, dass die ersten 2-3 min nicht nach dem Puls gedrückt wird, und lange Zone-2-Blöcke sagen „Puls steigt? Leichter werden" (Cardiac Drift wird also nicht mit Tempo bekämpft).

**Änderungen**

| Programm | Änderung | Grund |
|---|---|---|
| `puls-pyramide-2-3-4-3-2` | Niveau Leistung → **Fortgeschritten**; Label der Zone-3-Stufe nach Zone 4: „deutlich Druck weg, Puls sinkt 1-2 min verzögert, nicht nachregeln"; Summary ergänzt; Quelle Seiler 2013 | Offene Frage: **vertretbar ohne Pause.** 8 min Zone 4 entsprechen einer einzigen Wiederholung aus 4 x 8 min (Seiler 2013) und sind submaximal; der Abstieg über Zone 3 (8 min) und Zone 2 (10 min) ist eine aktive Erholung unter der Schwelle, bei der das Laktat sinkt. Weil der Puls nachläuft, muss die Leistung nach Zone 4 aber deutlich fallen, sonst bleibt man in Zone 4 (deshalb das Label). Mit nur 8 min Zone 4 ist die Einheit leichter als die Schwellenprogramme des Bestands für Fortgeschrittene (`schwelle-4x6`: 24 min Zone 4) und passt deshalb zu Fortgeschritten. |
| `puls-schwelle-4x10-z4` | Summary: in den letzten Blöcken sinkt das Tempo bei gleichem Puls, das ist gewollt; Quelle Seiler 2013 | 40 min Zone 4 liegen am oberen Rand dessen, was Seiler 2013 als wirksam zeigte (32 min); Cardiac Drift macht spätere Blöcke sonst härter. Puls-Führung begrenzt das automatisch, wenn man sie zulässt. Bleibt Leistung. |
| `puls-schwelle-2x20-z4` | Quelle Seiler 2013 ergänzt | Inhalt passt (unteres Zone 4, 6 min Pause, 12 min Einrudern). |
| `puls-hitze-z2-50` | Summary um Trink- und Abbruchhinweis ergänzt (Schwindel, Kopfschmerz, Übelkeit, Frösteln, Verwirrtheit); Quelle ACSM 2021 | Hinweis bei Hitze war nur indirekt („Tempo darf sinken"). |
| `puls-hitze-lang-80` | Summary: nur nach Hitzegewöhnung (etwa 10-14 Tage), sonst kurze Hitze-Einheit; Trink- und Abbruchhinweis; Quelle ACSM 2021 | 80 min bei Wärme sind auch in Zone 2 eine Hitzebelastung; Risiko vor allem für nicht Akklimatisierte und Ältere. |
| `puls-einstieg-z2-20` | Summary: wer pulssenkende Medikamente nimmt (z. B. Betablocker), rudert nach Gefühl („noch gut sprechen können"); Quelle ACSM 2011 | Puls-Zonen sind bei Betablockern zu tief; das erste Puls-Programm ist der Ort, an dem Einsteiger das lesen. |
| `puls-kraft-r16-z3` | Summary: bei Rückenbeschwerden lieber Schlagzahl 18-20 mit weniger Druck | Hohe Kraft pro Schlag bei 16 spm belastet die Lendenwirbelsäule; vor allem für Masters. |

**Geprüft und unverändert** (Auswahl): `puls-einstieg-deckel-5x5` und `puls-einstieg-technik-30` haben 5-min-Stufen mit 1 min Pause; der Coach greift erst nach 150 s ein, also nur in der zweiten Hälfte jeder Stufe. Für Zone 2 unkritisch (das Risiko ist höchstens, kurz unter der Zone zu liegen), deshalb nicht verlängert. `puls-z3-50-am-stueck` (50 min Zone 3) und `puls-ut1-3x20` bleiben Leistung. Die 90-min-Einheiten haben Trinkpausen bzw. sind Leistung.


## Umsetzung der offenen Punkte (29.11.2026)

- **Ohne Pulsgurt**: Vor dem Start eines Programms mit `hrLead`-Phasen ohne Pulssignal fragt die App kurz: „Dieses
  Programm wird nach Puls gesteuert. Ohne Pulsgurt führt dich ein ungefähres Tempo.“ – „Trotzdem starten“ oder
  „Pulsgurt verbinden“. Im HUD gilt das Ersatz-Tempo (`WorkoutPhase.heartRateFallbackPaceRange`), der Coach schweigt
  zum Puls (docs/schwelle/SPEC.md 9.1).
- **Hitze**: Die `puls-hitze-*`-Programme bleiben ausserhalb der Pläne. Im Sommerhalbjahr zeigt die Vorschau eines
  lockeren bzw. puls-geführten Programms (und der Tagesvorschlag) „Heisser Tag? Puls-Variante wählen“ mit der
  Hitze-Variante ähnlicher Dauer (±15 min): rund 40-65 min → `puls-hitze-z2-50`, rund 65-95 min →
  `puls-hitze-lang-80` (dort steht der Hinweis auf die Hitzegewöhnung).
- Gesundheitsfragen vor dem ersten harten Programm (Zone 4) für Einsteiger und ab 50 Jahren: betrifft hier
  `puls-schwelle-*` und `puls-pyramide-2-3-4-3-2` (alle Fortgeschritten/Leistung).
