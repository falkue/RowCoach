# Kennzahlen – UX-Review der Mockups v1 (29.11.2026)

Grundlage: `design/metriken/v1/a-training-*.png` (Erweiterte Kennzahlen je Fahrt) und `b-verlauf-*.png` (Kennzahlen im Verlauf), Quelle `design/metriken/build_mockups.py`. Massstab sind meine eigenen Regeln: `ux-review-rowing.md` Abschnitt 4–5 (Tokens, Schriftstufen, Glossar), `ux-synthese.md`, Variante „ruhig“ (`startscreen-ux-review.md`) und `APP-LOOK.md`.

**Kurzurteil:** Die Inhalte sind richtig gewählt, die Erklärsätze sind gut, und „Nicht berechnet“ ist vorbildlich. Beide Screens sind aber Dashboards ohne Hauptaussage. Auf dem iPhone sind die Diagramme unlesbar. Drei Begriffe und eine Einheit halten einer Prüfung nicht stand.

## Befund

| # | Schwere | Screen | Befund |
|---|---|---|---|
| 1 | **Blocker** | A, B iPhone | Die Diagramme werden als SVG verkleinert. Achsen, Hälften-Beschriftung und KW-Labels landen bei rund 3–4 pt (Leistung und Puls, Form, Zonen je Woche). |
| 2 | **Blocker** | A, B | Es gibt keine Hauptaussage. A zeigt vier gleich gewichtete Kacheln, ein grosses Diagramm und drei Karten, insgesamt rund 45 Zahlen. B zeigt sechs Karten mit je einem Diagramm. Nach 5 s weiss man nicht, ob die Fahrt bzw. die Entwicklung gut war. Der Titel nennt nur das Programm bzw. „Deine Entwicklung“. |
| 3 | **Blocker** | A, B | „W pro Herzschlag“ ist physikalisch falsch. 92 W / 134 /min = 0,69 W·min pro Schlag, also keine Watt je Schlag. Die Arbeit je Herzschlag wäre 92 × 60 / 134 = 41 J. Ein Professor stolpert darüber. |
| 4 | wichtig | A | „Zone 1 6 %“ liest sich als „Zone 16 %“. Puls und Leistung tragen dieselben Zonenfarben, aber verschiedene Namen (Zone 1–3 bzw. sehr locker/Grundlage/zügig) und verschiedene Grenzen. Grün heisst einmal „Zone 3“, einmal „zügig“. |
| 5 | wichtig | A | Das Diagramm Leistung und Puls hat zwei y-Achsen (40–120 W, 110–150 /min). Ob die Linien „flach nebeneinander“ laufen, hängt allein von der Skalierung ab. Die rechten Achsenwerte liegen nicht auf den Gitterlinien, „Pause“ wird von der gestrichelten Linie durchschnitten. Die Hälftengrenze fällt genau auf die Pause, und die 1. Hälfte enthält das Aufwärmen (Puls von 110 auf 130). Die Entkopplung ist so fachlich fragwürdig, und das Bild zeigt nicht, welche Abschnitte gezählt wurden. |
| 6 | wichtig | A, B | Farben brechen `APP-LOOK.md`: Leistung, Effizienzpunkte und die Fitnesslinie sind Kobalt hell, und das ist die Farbe für Interaktion (wirkt antippbar). Die Pulslinie ist #F24D4D, also `bad` und Zone 5 (wirkt wie Alarm). Ermüdung ist Zone-4-Orange, die Form Zone-3-Grün, und der Chip „mittel“ ist Kobalt hell wie ein Link. |
| 7 | wichtig | A, B | Begriffe: **„Form −9“** klingt nach „schlecht in Form“, gemeint ist „etwas müde, normal im Aufbau“. **„Fitness“** ist hier keine Fitness, sondern der Trainingsstand der letzten 6 Wochen. **„Effizienz“** heisst für Ruderer Technik (Meter pro Schlag). **„Entkopplung“** versteht ohne den Erklärsatz niemand. **„Belastung“** ist laut Glossar mehrdeutig (Phase gegen Anstrengung). **„80/20“** bleibt unerklärt. **„Ø 134 /min“** im Untertitel ist Puls, aber „/min“ ist laut Glossar die Schlagzahl. |
| 8 | wichtig | A | Die Balken „Meter pro Schlag“ beginnen nicht bei null: 10,4 m wirkt fast doppelt so hoch wie 8,4 m. Hell gegen dunkel ist nicht erklärt. Kachel und Karte zeigen dieselbe Zahl (9,8 m), und die Werte überlagern die weissen Schnittlinien. |
| 9 | wichtig | A | Die Karte „Gleichmässigkeit“ mischt drei Dinge: Schwankung, Einteilung und Erholungspuls. Der Erholungspuls stammt aus einer Pause mitten in einer Grundlage, also nicht nach einer Belastung, und taugt hier kaum. |
| 10 | wichtig | A↔B | Die Mockups widersprechen sich. A meldet „Trainingsform: zu wenig Fahrten mit Puls (3 von 6)“, B zeigt drei Monate Form. Die Effizienz in A vergleicht mit „deinen letzten 6 Grundlagen“. „Variabilität des Herzschlags“ steht nicht im Kennzahlenplan. |
| 11 | wichtig | B | „Belastung und Zonen je Woche“ zeigt Minuten je Zone, keine Belastungspunkte. Die Belastungspunkte je Woche fehlen also. Ausserdem gibt es keine y-Achse, und fünf Zonen sind zu fein für die Aussage „79 % locker“. Grün, Orange und Rot sind bei Rot-Grün-Schwäche schwer zu trennen. |
| 12 | wichtig | B | In der Entkopplung sind die 5-%-Linie, die Trendlinie und die Punkte alle grün, auch Punkte über 5 % („mittel“). „Grüne Linie: 5 %“ ist damit mehrdeutig. |
| 13 | wichtig | A, B | Es fehlen die Unsicher- und Leer-Zustände je Karte. Wie sieht die Entkopplung bei einer Intervallfahrt aus, wie die Effizienz bei 2 Punkten oder der Zeitraum „Woche“ mit 3 Punkten im Trend? |
| 14 | wichtig | A, B | Barrierefreiheit: Erklärsätze in `text3` (weiss 40 %) haben auf `card` nur 3,8:1 (AA verlangt 4,5:1). Legenden und Chips haben 12 pt, Kicker 12 pt, Hinweise 13 pt; meine Untergrenze im Menü ist 14 pt. Die Schriftgrössen sind fest, Dynamic Type fehlt. Es gibt keine VoiceOver-Beschreibung der Diagramme. |
| 15 | wichtig | A, B | Die Navigation zeigt keine Tipp-Ziele. Kacheln und Karten haben keinen Chevron, Punkte im Trend führen nicht zur Fahrt. Die Erklärung steckt teils im ⓘ der Navigationsleiste, teils in Fusszeilen. |
| 16 | klein | A, B | Der Kicker wiederholt den Titel der Navigationsleiste („Erweiterte Kennzahlen“ steht zweimal, „Kennzahlen im Verlauf“ ebenso). |
| 17 | klein | A iPhone | Die Navigationsleiste ist zweizeilig („Zusammenfassung“ / „Erweiterte Kennzahlen“). Zahlen brechen um („11 / 214 m“, „9,6 / m“), und die Einheit „W pro / Herzschlag“ reisst mit Lücke auseinander. Die Kacheln haben 2 Spalten bei rund 150 pt Breite. |
| 18 | klein | B | „Schwelle 121 W seit 29.11.“ ist kein Bestwert. „Form −9“ passt nicht zu Fitness 37 − Ermüdung 47 = −10 (Stichtag erklären oder gleich rechnen). Der Zeitraum „Woche“ ist zu kurz für Trends. |

Gut und beibehalten: der Satz „Ziel war Zone 2: 81 % der Zeit lagst du dort“, „Nicht berechnet“ mit Grund und Mindestzahl, Vergleiche nur mit eigenen Fahrten, die gelbe Markierung von „diese Woche“ (Gelb = du/heute), die Kobalt-Fläche im Zeitraumwähler.

## Vorschläge für v2

**Regel wie bei Variante „ruhig“:** Oben steht ein Satz als Hauptaussage. Darunter folgen höchstens 3 Kacheln und **ein** Diagramm. Alles andere liegt einen Tipp tiefer. Jede Kachel und jede Karte ist antippbar (Chevron ›) und öffnet ein Detail mit Definition, Faustwert, Verlauf dieser Kennzahl und „Warum fehlt das?“.

### A – Erweiterte Kennzahlen je Fahrt

| Ebene | Inhalt |
|---|---|
| **Kopf** | Navigationsleiste „Kennzahlen“ (Zurück-Taste vom System gekürzt), ohne Kicker. Titel (pageTitle) „Grundlage nach Puls, 60 min“. Untertitel „So, 29.11. · Amstel · 11 214 m · Ø 92 W · Ø Puls 134“, mit schmalen festen Leerzeichen in Zahlen. |
| **Hauptaussage** | Ein Satz, 24 pt iPad / 20 pt iPhone, halbfett, mit Symbol, gebildet nach Regeln: „Ruhige Grundlage: Dein Puls blieb stabil, und du leistest 4 % mehr je Herzschlag als üblich.“ Nicht auswertbar: „Kurze Fahrt – wir zeigen nur Belastung und Zonen.“ |
| **3 Kacheln** (je Fahrtyp) | 1 **Belastungspunkte** 58: „1 h an deiner Schwelle = 100“. Chip neutral grau „mittel“ statt Kobalt. 2 **Leistung je Herzschlag**: Hauptwert relativ „+4 %“, darunter „41 J je Schlag · üblich 39 J“ (oder „0,69 W je Puls“ ohne „pro Herzschlag“). 3 bei Grundlage ≥ 20 min **Puls-Drift** (statt „Entkopplung“) 3,9 %: „Puls stieg in der 2. Hälfte kaum – gut“. Bei Intervallen stattdessen **Einteilung** (2. gegen 1. Hälfte) bzw. je Intervall, bei Belastungsende der **Erholungspuls**. |
| **1 Diagramm** | Ein Panel mit **Leistung je Puls über die Zeit** (eine Linie) statt zwei y-Achsen. Ausgewertete Abschnitte als helle Bänder (1. und 2. Hälfte ohne Aufwärmen 10 min und ohne Pause), Mittelwert je Hälfte als kurze Linie mit Direktbeschriftung „0,70“ / „0,67“. Alternativ zwei gestapelte Panels (Leistung, Puls) mit gemeinsamer Zeitachse. Farben: Leistung weiss, Puls Rosé (z. B. #FF7A9A, nicht `bad`), keine Linkfarbe. |
| **Zonen** | Ein Balken, und zwar der, nach dem das Programm steuert (hier Puls). Segmente mit Namen „locker · Grundlage · zügig · Schwelle · hart“, „Zone 2“ nur klein. Legende als „Grundlage · 81 %“ (Mittelpunkt), darunter der vorhandene Satz „Ziel war …“. Der zweite Balken liegt im Detail. |
| **Eine Ebene tiefer** | Meter und Arbeit pro Schlag je Schlagzahlklasse als **Punktdiagramm** (heute ● gegen Schnitt 90 Tage ○, Achse ab 0 oder Differenz „+0,2 m“), dazu der Zeitanteil je Klasse. Gleichmässigkeit (Schwankung, Variabilitätsindex), gewichtete Leistung und Intensität (im Detail der Belastungspunkte), zweiter Zonenbalken. |
| **Nicht berechnet** | Bleibt als ruhige Zeile unten, nur für Kennzahlen dieser Fahrt: „Puls-Drift: Fahrt nicht gleichmässig genug“. „Trainingsform über Wochen“ gehört nach B, „Variabilität des Herzschlags“ fällt weg. |

### B – Kennzahlen im Verlauf

| Ebene | Inhalt |
|---|---|
| **Kopf** | Titel „Deine Entwicklung“, Zeitraum **4 Wochen · 3 Monate · Jahr** (Woche entfällt, sie steht im Verlauf). |
| **Hauptaussage** | „In 3 Monaten leistest du 9 % mehr bei gleichem Puls. Diese Woche etwas müde – normal im Aufbau.“ |
| **Karte 1 – Frische** | Statt „Form −9“ eine Skala in drei Feldern **müde · im Training · frisch**, Marker auf „im Training“, Zahl klein. Darunter nur die Linie **Trainingsstand** (bisher Fitness); Ermüdung und Frische im Detail. Die Linien in neutralen Tönen (weiss, grau), nicht in Zonen- oder Linkfarben. |
| **Karte 2 – Leistung je Herzschlag** | Wie bisher (Punkte und Trend), Punkte grau, Trend weiss, Einheit siehe 3. Ein Punkt öffnet die Fahrt (A). Die Puls-Drift je Einheit liegt im Detail als zweite Reihe (Band 0–5 % hellgrün hinterlegt, Punkte neutral, Punkte über 5 % mit Form ▲). |
| **Karte 3 – Belastung je Woche** | Balken = **Belastungspunkte** mit y-Achse. Die Füllung zeigt **locker (Zone 1–2) · mittel (3) · hart (4–5)**, drei Töne mit Direktbeschriftung im letzten Balken. Satz: „Diese Woche 79 % locker – Ziel: rund 80 % locker, 20 % hart.“ |
| **Eine Ebene tiefer** | Meter pro Schlag je Schlagzahlklasse, Zonen je Woche in fünf Stufen. **Bestwerte** als eigene Zeile „Bestwerte ›“ (ohne Schwelle). |
| **Leer/unsicher** | Weniger als die Mindestzahl: Diagramm als graue Platzhalterform, Satz „Noch 3 Grundlagen mit Puls, dann siehst du hier deinen Trend.“ Werte aus wenigen Punkten mit „unsicher“-Chip und gestrichelter Trendlinie. |

### Für beide Screens

- **Masse iPad (pt):** Titel pageTitle, Hauptaussage 24, Kachelwert 40, Einheit 17, Kachelbeschriftung 14 (Versalien), Text 17–19, Diagrammachsen mindestens 12, nichts unter 14 ausser Achsen. iPhone: Hauptaussage 20, Kachelwert 34, Text 17, Achsen 11–12. Erklärsätze in `text2`, nie `text3`.
- **iPhone:** Kacheln einspaltig als Listenzeilen (Name links, Wert und Chip rechts, 72 pt hoch). Diagramme in Swift Charts mit echter Breite neu gezeichnet statt verkleinert, höchstens 4 Achsenlabels.
- **Dynamic Type:** Textstile bzw. `@ScaledMetric`. Ab Grösse XXL ein- statt zweispaltig auf dem iPad, Diagramme werden höher statt kleiner.
- **Chips:** feste Sprache mit Symbol: „✓ gut“, „– üblich“, „▲ beachten“. Die Farbe (`ok`/neutral/`warn`) ist nur zusätzlich. „+0,2 m“ wird zu „✓ +0,2 m mehr als üblich“.
- **VoiceOver:** Jede Kachel ist ein Element („Puls-Drift, 3,9 Prozent, gut. Doppeltippen für Details“). Diagramme bekommen `accessibilityChartDescriptor` (Audio Graphs) und als Label die Hauptaussage.
- **Glossar ergänzen** (in `ux-review-rowing.md` Abschnitt 5): Belastungspunkte (nie „Belastung“ allein), Leistung je Herzschlag (statt Effizienz), Puls-Drift (Fachbegriff „aerobe Entkopplung“ nur im Detail), Trainingsstand / Ermüdung / Frische (statt Fitness/Form), Puls immer mit Wort („Puls 134“), „/min“ allein nur für die Schlagzahl.
- **Erholungspuls:** nur nach dem letzten Intervall bzw. am Fahrtende zeigen, als Trend gegen eigene Werte, ohne klinische Wertung im Text.

## Runde 2 (v2, 29.11.2026)

Geprüft: `design/metriken/v2/` (a1-grundlage, a2-intervalle, b-verlauf, je iPad und iPhone).

**Gelöst:**
- Hauptaussage als Satz oben (2) und lesbare iPhone-Diagramme (1). Die Einheit Joule je Schlag ist richtig (3).
- Die Kacheln wechseln je Fahrtyp. iPhone einspaltig, Chevrons an Karten und Zeilen, neutrale Chips mit Symbol.
- Leistung weiss, Puls rosé. Intensität als locker/mittel/hart, Belastungspunkte je Woche mit Achse, Frische als Skala.
- Neue Begriffe (Puls-Drift, Trainingsstand), Zeitraum ohne „Woche“, Erklärtexte heller.
- Gut neu: die Tabelle je Wiederholung und die Leistungskurve mit 2000-m-Prognose und Spanne.

**Urteil: bereit zur Umsetzung, sobald diese Muss-Änderungen drin sind** (alle klein):
1. **iPhone a1:** Die y-Achsenwerte links sind angeschnitten, „80 W“ liest sich als „30 W“. Die Werte brauchen eigenen Rand, und rechts fehlt die Einheit „/min“.
2. **a2 „Dieselbe Einheit, die letzten 3 Male“:** Die Balken beginnen bei rund 115 W, 139 gegen 145 W wirkt wie +30 %. Entweder Achse ab 0 oder Punkte mit Differenz. Die Aussage +3 W steht ausserdem dreimal da (Hauptaussage, Kachel, Diagramm). Die Kachel durch „Erholungspuls“ ersetzen.
3. **b:** Leistungskurve und Leistung je Herzschlag sind wieder in Kobalt hell (Interaktionsfarbe), wie in v1 Punkt 6. Sie gehören in Weiss bzw. Grau. Die Beschriftung „Schwelle 121 W“ ist gelb (Gelb = du) in `text2` ändern. Auf dem iPhone liegt sie auf der Kurve.
4. **Leer- und Unsicher-Zustände fehlen weiter (13).** „Nicht berechnet“ ist ganz weggefallen. Vor der Umsetzung braucht es je Karte einen Zustand: Fahrt zu kurz oder ungleichmässig für Puls-Drift, kein Brustgurt, weniger als die Mindestzahl Punkte im Trend.
5. **Texte stimmig machen:**
   - Die Hauptaussage in b sagt „eher müde“, der Marker steht auf „im Training“.
   - „Abfall 1. → 4. −4,7 %“ ist eine doppelte Verneinung; besser „Abfall 4,7 %“.
   - Kacheltitel „Belastungspunkte“ statt „Belastung“ (Glossar).
   - Die x-Achse der Leistungskurve braucht Einheiten („2 min … 60 min“).
   - Der Titel „Bereit für den Test?“ passt nur, wenn ein Test ansteht; sonst „Frische“.
6. **a2-Tabelle:** Der Satz „Grün wäre im Ziel, gelb knapp daneben“ spricht von Farben, die Zeilen zeigen aber keine. Also ✓ bzw. ▲ je Zeile setzen und den Satz kürzen.

**Klein:**
- Der Kicker doppelt den Titel der Navigationsleiste und bricht auf dem iPhone in b um.
- Puls-Drift ist auf dem iPad 2,2 %, auf dem iPhone 2,4 %.
- „Drag 118“ besser als „Widerstand (Drag-Faktor) 118“.
- Der Intensitätsbalken in a1 („Grundlage nach Puls“) zählt nach Leistung und nicht nach Puls.
- Den medizinischen Hinweis einmal je Screen klein lassen, die Langfassung hinter ⓘ.

**Für die Umsetzung festhalten:**
- VoiceOver-Labels je Kachel und `accessibilityChartDescriptor`.
- Dynamic Type bis AX2, Diagramme dabei höher statt kleiner.
- „Im Vergleich“ (Altersbestleistung, Bevölkerung) nur mit Quelle und Band anzeigen, wie im Mockup.
