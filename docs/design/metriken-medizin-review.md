# Erweiterte Kennzahlen und Verlauf: Sportmedizinisches Gutachten (29.11.2026)

Geprüft: `design/metriken/v1/a-training-*.png`, `b-verlauf-*.png`, `build_mockups.py`, `docs/schwelle/SPEC.md` (Zonen).
Profil im Mockup: HFmax 170, Ruhepuls 48, Schwelle (T) 121 W. Die App ist kein Medizinprodukt. Daraus folgt: Sie
beschreibt Training. Sie bewertet keine Gesundheit und warnt nicht automatisch aus Pulsdaten.

**Gesamturteil:** Die Auswahl der Kennzahlen ist für Fitnessruderer vertretbar und gut erklärt. Drei Punkte müssen
vor der Umsetzung geändert werden: Der Erholungspuls trägt eine klinische Schwelle in den Trainingsalltag. Zonen und
Kurven im Mockup passen nicht zusammen. Die Rampenrate ist für eine Fitness um 37 zu grosszügig.

## Befunde

**1. Erholungspuls: keine Schwelle, kein „gutes Zeichen“ (muss).** Cole 1999 misst den Abfall vom *Spitzenpuls eines
symptomlimitierten klinischen Belastungstests* bis 1 min danach, mit festem Auslaufprotokoll. Mit ≤ 12/min galten 26 %
der 2428 Patienten als auffällig, adjustiertes Sterberisiko 2,0 (1,5–2,7). Der Grenzwert hängt am Protokoll; im Liegen
nach Stressecho galt ≤ 18/min. Im Mockup stammt der Wert aus einer Pause bei rund 80 % HFmax mitten in einer lockeren
Fahrt. Dort ist er nicht vergleichbar. Wie stark der Puls fällt, hängt vom Ausgangspuls ab, vom Weiterpaddeln oder
Stillsitzen und von der Verzögerung des Sensors. Ein Uhrensensor am Handgelenk kann einen Wert ≤ 12 vortäuschen und
damit unnötig Angst machen. Empfehlung:
- Den Wert nur nach harter Belastung zeigen (Ende eines Tests oder Intervalls, ≥ 85 % HFmax, mindestens 3 min), und
  nur als *eigenen Verlauf* („schneller als dein Mittel“). Keine absolute Grenze, keine Farbe Rot, nie „≤ 12“.
- Den Satz „Ein Pulsabfall von mehr als 20 /min in der ersten Minute ist ein gutes Zeichen“ streichen.
- Text: *„Erholungspuls: Wie stark dein Puls in der ersten Minute nach einer harten Belastung fällt. Er ist nur mit
  deinen eigenen Werten vergleichbar, und zwar unter ähnlichen Bedingungen (gleiche Belastung, gleich ausgerudert). Ein
  schnellerer Abfall als sonst passt oft zu guter Erholung.“*

**2. Zonen im Mockup widersprechen der Spezifikation (muss).** 92 W bei T = 121 W sind 76 % T. Nach SPEC 4.1 ist das
schon Zone 3 (UT1, 75–88 %), nicht „Grundlage 78 %“. Der Puls liegt in der 2. Hälfte bei 141–145. Das sind 83–85 %
HFmax, nach Concept2 also Zone 4 (80–90 %), und nach Herzfrequenzreserve (Karvonen) 76–80 %, also UT1. Eine Fahrt mit
dem Titel „Grundlage nach Puls“ und „81 % in Zone 2“ ist so nicht möglich. Die Beispieldaten deshalb neu erzeugen
(z. B. 110–118/min, 70–80 W) und die Zonen in App und Mockup aus *einer* Funktion rechnen. Ausserdem gehört zu jeder
Pulszone die Angabe, woher HFmax stammt („geschätzt“ oder „gemessen“, siehe 9).

**3. Form/Ermüdung: Rampenrate an die Fitness koppeln, „Risiko“ weich formulieren (muss).** Bei einer Fitness unter
45 gilt laut TrainingPeaks erst ein Anstieg bis 3 Punkte pro Woche als risikoarm. 4–8 Punkte pro Woche gelten nur
allgemein als vertretbar, und hohe Rampen höchstens eine Woche lang. Die geplante Schwelle „5–7 Punkte pro Woche über
4 Wochen“ hiesse +20–28 Punkte, also +60–75 % in einem Monat. Das ist für Masters-Fitnessruderer zu viel. Vorschlag:
Hinweis, wenn die Fitness 2 Wochen hintereinander um mehr als 5 Punkte pro Woche steigt, oder um mehr als 3 bei
Fitness < 45. Grundsätzliche Grenzen des Modells: Es ist ein Impuls-Antwort-Modell mit festen Zeitkonstanten (42/7
Tage). Es weiss nichts über Schlaf, Stress, Krankheit oder andere Sportarten. Für Verletzungen und Übertraining ist es
nicht validiert (Hellard 2006). Bei Belastung nur aus der Leistung fehlen Fahrten ohne Schwelle. Nach einer neuen
Schwelle springen alle Werte, also den Wechsel in der Kurve markieren. Rechenfehler: 37 − 47 = −10, angezeigt ist −9.
Text zur Rampe: *„Deine Fitness steigt seit zwei Wochen schneller als üblich. Das ist oft gewollt; plane bald eine
leichtere Woche ein, damit dein Körper nachkommt.“* Kein Wort „Verletzungsrisiko“.

**4. „Effizienz“ und „W pro Herzschlag“ sind physikalisch falsch benannt (muss).** 92 W / 134 min⁻¹ = 0,69 W pro
Schlag/min. Pro *Herzschlag* wären es 92 W × 60 s / 134 = 41 J. „Effizienz“ legt zudem einen mechanischen
Wirkungsgrad nahe. Vorschlag: „Watt pro Puls“ (Einheit „W pro Schlag/min“) oder „Leistung je Puls“; im Info-Text
„Efficiency Factor (Coggan)“. Den Bestwert „Höchste Effizienz“ streichen. Er belohnt kühle Tage, Messfehler und Puls
senkende Medikamente, nicht Fitness.

**5. Leistung je Puls: Unterschiede unter etwa 5 % nicht werten (sollte).** Der Puls schwankt bei gleicher Last von Tag
zu Tag um einige Schläge, Hitze und Flüssigkeitsmangel verschieben ihn deutlich (Achten & Jeukendrup 2003). „+4 %
besser“ nach einer einzigen Fahrt liegt im Rauschen. Vergleichen nur bei gleicher Zone (nach Leistung), Dauer ≥ 20 min,
ohne die ersten 10 min. Pfeil oder Farbe erst ab ±5 % oder als Trend über ≥ 6 Fahrten. Störgrössen im Info-Text nennen
(Textvorschlag unten).

**6. Entkopplung: Rechenfenster festlegen (sollte).** <5 % / 5–10 % / >10 % sind Faustwerte aus dem Radsport (Friel)
für gleichmässige Fahrten nahe der aeroben Schwelle. Für das Rudern gibt es keine eigene Validierung. Vorgaben:
zusammenhängend ≥ 20 min, *ohne Pause* (eine Pause setzt den Pulsanstieg zurück), die ersten 10 min (Aufwärmen) nicht
mitrechnen, Leistung gleichmässig (Schwankung < 8 %). Sonst „nicht berechnet“. Im Mockup liegt die Pause in der Mitte
und das Aufwärmen in der 1. Hälfte. Das verfälscht den Wert. Aus den gezeigten Hälften ergeben sich zudem 4,3 %, nicht
3,9 %. Bei > 10 % kein Warnton, sondern: *„Dein Puls ist in der 2. Hälfte deutlich gestiegen. Häufige Gründe: Tempo
für heute zu hoch, warmer Raum, zu wenig getrunken, müde. Versuch es beim nächsten Mal etwas ruhiger.“*

**7. Belastungspunkte und Intensität (kann).** Die Formel (h × IF² × 100) passt, 58 Punkte stimmen. Die Intensität mit
der gewichteten Leistung rechnen, nicht mit der Durchschnittsleistung (Text sagt „76 % deiner Schwelle“), und Pausen
ausnehmen. Die Bewertung „mittel“ ist ohne Bezug zur eigenen Woche wenig aussagekräftig. Besser „≈ 40 % deiner
üblichen Woche“.

**8. Zonen je Woche und 80/20 (kann).** Zeit in Pulszonen unterschätzt den harten Anteil bei Intervallen, weil der Puls
nachläuft. Seiler wertete Intervalle deshalb nach Einheitenziel. Für 80/20 die Zeit in Leistungszonen nehmen oder nach
Einheitenziel zählen; Pulszonen dazu als Ergänzung zeigen.

**9. Puls senkende Medikamente, geschätztes HFmax, Sensor (muss).** Betablocker und manche Antiarrhythmika senken
Puls und HFmax. Dann sind Pulszonen, Leistung je Puls und Erholungspuls nicht verwertbar. Im Profil deshalb ein
Schalter: *„Ich nehme Medikamente, die den Puls beeinflussen (z. B. Betablocker)“* → Pulskennzahlen aus, Steuerung nur
nach Leistung und Gefühl. Wenn HFmax nur geschätzt ist (Tanaka, Streuung etwa ±10/min): Pulszonen als „ungefähr“
kennzeichnen. Sensoren am Handgelenk messen beim Rudern oft die Schlagzahl statt des Pulses (gleicher Takt, Handgelenk
gebeugt). Plausibilität prüfen: Puls ≈ Schlagzahl oder Sprünge > 30/min in 5 s → *„Pulsdaten unsicher (Sensor?) –
Kennzahlen nach Puls nicht berechnet.“*

**10. Warnzeichen: statischer Hinweis, keine Diagnose aus Daten (muss).** Die App soll aus Pulsdaten keine
Herzrhythmusstörung, kein „krankhaft“ und keine Arztempfehlung ableiten. Ein ungewöhnlich hoher Puls bei leichter Last
ist meist ein Messfehler oder eine Folge von Hitze oder Infekt. Für einen hohen Puls genügt ein neutraler Hinweis auf
die Daten (siehe 9). Unter „Info / Sicherheit“ und einmalig beim ersten Pulstraining dagegen ein fester Text. Das
entspricht sinngemäss dem Rat der ESC (2020). Leitlinientext nicht übernehmen: Die ESC verlangt für die Nutzung in
Software eine Lizenz.

> **Auf deinen Körper hören.** Hör auf und lass dich ärztlich untersuchen, wenn beim Training Druck oder Schmerz in
> der Brust auftritt, ungewöhnliche Atemnot, Schwindel oder Ohnmachtsgefühl, Herzstolpern oder Herzrasen ohne Grund.
> Bei Brustschmerz, der nicht nach wenigen Minuten nachlässt, den Notruf wählen. Wenn du eine Herzerkrankung hast,
> lange inaktiv warst oder Medikamente für Herz oder Blutdruck nimmst, sprich vor intensivem Training mit deiner
> Ärztin oder deinem Arzt. RowCoach misst Training, nicht Gesundheit, und erkennt keine Herzprobleme.

**11. Was fehlt (sollte/kann).**
- *Gefühlte Anstrengung nach jeder Fahrt* (1–10, „Wie hart war's?“) und daraus Belastung = Minuten × Anstrengung
  (Foster 2001) (sollte). Das kostet nichts, ist robust, funktioniert ohne Puls und mit Medikamenten und bildet
  Ermüdung ab, die die Leistungsdaten nicht zeigen.
- *Ruhepuls-Trend* (kann). Nur morgens, liegend, aus dem Gurt oder der Uhr, als Linie gegen den eigenen Normalwert.
  Hinweis nur bei „mehrere Tage deutlich über deinem Normalwert“: *„Dein Ruhepuls ist seit einigen Tagen höher als
  sonst. Das kommt bei Müdigkeit, Stress, schlechtem Schlaf oder einem beginnenden Infekt vor – ein lockerer Tag tut
  dann gut.“* Kein einzelner Marker beweist Übertraining (ECSS/ACSM 2013).
- *Erholungs-Hinweis aus mehreren Signalen* (kann): Form unter etwa −20 über mehrere Tage *und* Anstrengung steigt bei
  gleicher Leistung *oder* Ruhepuls erhöht. Dann ruhigere Tage vorschlagen, ohne Begriffe wie „Übertraining“.
- *Meter pro Schlag* vom Widerstand abhängig machen (kann): nur bei ähnlicher Klappenstellung (drag factor)
  vergleichen, sonst ist der Vergleich falsch.
- *„Zu wenige Daten“* durchgehend anzeigen (gut gelöst unter „Nicht berechnet“). Form/Fitness erst nach etwa 6 Wochen
  mit Daten deuten; davor „baut sich auf“.

## Textvorschläge (Info-Seiten)

- **Leistung je Puls:** *„Watt geteilt durch deinen Durchschnittspuls, nur aus ruhigen, gleichmässigen Fahrten ab
  20 min. Steigt der Wert über Wochen, leistest du bei gleichem Puls mehr. Einzelne Tage schwanken: Wärme im Raum, wenig
  Schlaf, Kaffee, ein Infekt, Höhe, Tageszeit, Medikamente und Messfehler des Pulssensors verändern den Puls. Achte auf
  den Trend, nicht auf eine einzelne Fahrt.“*
- **Form:** *„Fitness ist deine Belastung der letzten 6 Wochen, Ermüdung die der letzten 7 Tage, Form die Differenz.
  Zwischen −10 und +10 ist normal. Deutlich negativ über mehrere Tage heisst: Erholung einplanen. Das Modell kennt nur
  dein Rudern – Schlaf, Stress und anderer Sport fehlen. Dein Gefühl zählt mehr als die Zahl.“*
- **Maximalpuls geschätzt:** *„Dein Maximalpuls ist aus dem Alter geschätzt und kann um rund 10 Schläge danebenliegen.
  Die Pulszonen sind deshalb nur ungefähr. Genauer wird es mit einem Schwellentest oder einem gemessenen Wert.“*

## Quellen

- Cole CR et al. (1999): Heart-rate recovery immediately after exercise as a predictor of mortality. NEJM 341:1351–7.
  https://pubmed.ncbi.nlm.nih.gov/10536127/ (Fundus study:1095)
- TrainingPeaks: Why Ramp Rate Is an Important Training Metric.
  https://www.trainingpeaks.com/learn/articles/why-ramp-rate-is-an-important-training-metric/ (Fundus practice:1005)
- Friel J / TrainingPeaks: Aerobic Endurance and Decoupling.
  https://www.trainingpeaks.com/learn/articles/aerobic-endurance-and-decoupling/ (Fundus practice:1004)
- Meeusen R et al. (2013): Prevention, diagnosis and treatment of the overtraining syndrome. ECSS/ACSM consensus, MSSE
  45:186–205. https://pubmed.ncbi.nlm.nih.gov/23247672/ (Fundus study:1096)
- ESC (2020): Guidelines on sports cardiology and exercise in patients with cardiovascular disease, Eur Heart J
  42:17–96, https://pubmed.ncbi.nlm.nih.gov/32860412/; Pressemitteilung (Warnzeichen):
  https://www.escardio.org/The-ESC/Press-Office/Press-releases/can-people-with-heart-disease-exercise-safely (Fundus quote:608)
- Achten J, Jeukendrup AE (2003): Heart rate monitoring: applications and limitations. Sports Med 33:517–38.
  https://doi.org/10.2165/00007256-200333070-00004 (Fundus study:1088)
- Seiler S (2009): Intervals, Thresholds, and Long Slow Distance. Sportscience 13. https://sportsci.org/2009/ss.htm (Fundus study:1090)
- Hellard P et al. (2006): Assessing the limitations of the Banister model in monitoring training. J Sports Sci
  24:509–20. https://doi.org/10.1080/02640410500244697
- Tanaka H et al. (2001): Age-predicted maximal heart rate revisited. JACC 37:153–6.
  https://doi.org/10.1016/s0735-1097(00)01054-8 (Fundus fact:2447)
- Concept2: Heart Rate Training with Your Concept2 Erg. https://www.concept2.com/blog/heart-rate-training-with-your-concept2-erg (Fundus fact:2472)
- Foster C et al. (2001): A new approach to monitoring exercise training. J Strength Cond Res 15:109–15.
  https://pubmed.ncbi.nlm.nih.gov/11708692/
- Riebe D et al. (2015): Updating ACSM's recommendations for exercise preparticipation health screening. MSSE
  47:2473–9. https://doi.org/10.1249/MSS.0000000000000664

Recherche: Zotero (`zrag`) war blockiert (Zotero-API belegt), deshalb Fundus und Web. Alle neuen Fundus-Einträge
unverified. Foster 2001 und Riebe 2015 sind aus dem Gedächtnis zitiert und nicht online geprüft. Vor einer
Veröffentlichung DOI und Seiten nachprüfen.

## Runde 2 (v2, 29.11.2026)

**Urteil:** Fast alle Muss-Punkte aus Runde 1 sind gelöst. Gelöst sind der Erholungspuls (nach der 4. Wiederholung,
verglichen mit dem eigenen Schnitt), die Zonen (84 W = 69 % T, Puls 114 = 67 % HFmax, beides Zone 2), die Joule je
Herzschlag (84 × 60 / 114 = 44 J), der Sicherheitstext, der Hinweis auf Betablocker und Brustgurt sowie Frische
(33 − 40 = −7). Offen bleibt die Rampenregel aus Befund 3: v2 zeigt nur „+1,0 pro Woche“, die Hinweisregel samt Text
fehlt in Spezifikation und Mockup. Die neuen Elemente sind medizinisch vertretbar, wenn die vier Muss-Änderungen unten
umgesetzt werden.

**Muss-Änderungen:**
1. **„Bereit für den Test?“ braucht eine kurze Selbstprüfung, nicht nur Frische.** Ein Maximaltest ist die
   belastendste Einheit. Gerechnete Frische sagt nichts über Infekte. Vor dem Start fragen: *„Fühlst du dich gesund?
   Kein Fieber oder Infekt in den letzten Tagen, keine Beschwerden beim letzten Training?“* Lautet die Antwort nein:
   *„Dann heute locker oder Pause – den Test holst du nach, wenn du wieder ganz fit bist.“* Beim ersten Maximaltest
   einmal ergänzen: *„Warst du lange inaktiv oder hast du eine Herz- oder Kreislauferkrankung, sprich vorher mit deiner
   Ärztin oder deinem Arzt.“* (ACSM-Vorsorge, Riebe 2015).
2. **„Einordnung Ausdauer (Bevölkerung)“ ohne Gesundheitsdeutung.** Die Normen nach Väisänen 2024 beziehen sich nach
   meinem Verständnis auf die maximale Sauerstoffaufnahme je kg Körpergewicht; das bitte an der Quelle prüfen. Ist es
   so, braucht die Schätzung aus der 2000-m-Zeit Körpergewicht und Geschlecht, und ihr Fehler ist gross. Weil niedrige
   Ausdauer mit Sterblichkeit zusammenhängt, liest man ein „untere Hälfte“ leicht als Gesundheitsurteil. Deshalb nur
   grobe Bänder (Drittel), ohne Zahl und ohne Perzentil. Den Wert nur zeigen, wenn Gewicht und Geschlecht eingegeben
   sind. Für das untere Band nie „unterdurchschnittlich“ schreiben, sondern: *„Hier holst du mit regelmässigem Training
   am meisten heraus.“* Ein Info-Satz gehört dazu: *„Grobe Schätzung, kein Gesundheitstest.“*
3. **Prognose und Leistungskurve stimmen nicht überein, und die Spanne ist zu eng.** 8:55 für 2000 m entspricht etwa
   146 W. Die Kurve zeigt bei 9 min rund 135 W, also eher 9:10. Die Spanne von ±2 % deckt nur die Tagesform ab. Die
   Unsicherheit des Modells (Hochrechnung aus Fahrten, die nicht maximal waren) liegt nach SPEC bei 5–6 %. Die Spanne
   aus σ der Schwellenschätzung rechnen und kennzeichnen, wenn kein echter Maximalwert nahe 7–10 min vorliegt.
4. **Den Sicherheitstext auf allen Kennzahlen-Seiten gleich zeigen.** a1 hat nur den Hinweis auf den Brustgurt. Den
   Satz aus Runde 1 ergänzen: „Bei Brustschmerz, der nicht nach wenigen Minuten nachlässt, den Notruf wählen.“

**Ohne Einwand:** Altersbereinigung (Fair 2025) als Sportvergleich mit Gewichtsklasse und Geschlecht wie bei Concept2.
Das Kriterium „Abfall 1. → 4. < 5 %“ als Trainer-Faustwert. Die Belastung je Woche mit der 80/20-Formulierung.
Leistung je Herzschlag mit dem Hinweis auf Störgrössen.

## Umsetzung (29.11.2026)

- Runde 2, Punkt 1 (Selbstprüfung vor Tests): vor jedem Test die Frage nach dem Tagesbefinden, beim ersten Mal mit
  dem Hinweis auf ärztliche Rücksprache; bei „Nein“ eine lockere Einheit als Empfehlung, Start trotzdem möglich
  (docs/schwelle/SPEC.md 9.1).
- Befund 9 bzw. Nr. 5 (Sensor): `HeartRateSafetyMonitor` erkennt Puls an der Schlagzahl (±3, auch das Doppelte,
  ≥ 60 s) und zu tiefen Puls bei hoher Leistung; einmal je Fahrt ein Banner, die Fahrt trägt
  `WorkoutRecord.heartRateUnreliable`. Ältere Fahrten prüft `heartRateIsUnreliable(…)`. Die Kennzahlen-Screens sollen
  Puls-Kennzahlen solcher Fahrten als unsicher ausweisen bzw. nicht werten.
- Befund 3 (Rampe): Logik `MetricsTrend.rampHint` mit Test; Text und Anzeige bei den Kennzahlen-Screens.
