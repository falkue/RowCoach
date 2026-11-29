# Gutachten Metriken-Mockups v1 aus Sportlersicht (29.11.2026)

Geprüft: `design/metriken/v1/a-training-*.png` („Erweiterte Kennzahlen“), `b-verlauf-*.png` („Kennzahlen im Verlauf“), `build_mockups.py`, `docs/schwelle/SPEC.md`. Perspektive: ehemalige Leistungsruderin, heute Masters, 5–7 Einheiten pro Woche auf dem Erg und im Boot, kennt TrainingPeaks, intervals.icu, ErgData, RP3.

**Kurzurteil:** Sauber gebaut, aber es ist ein Radfahrer-Dashboard mit Ruderfarben. Die Screens beantworten „Wie war die Grundlage heute?“ gut. Sie beantworten nicht die drei Fragen, wegen derer ich die Seite öffne: **Wo stehe ich (2k-Prognose)? Werde ich schneller (gleiche Einheit, gleiche Wiederholung)? Bin ich frisch genug für den Test?**

## Top 5 Änderungen

1. **Oben im Verlauf: Leistungskurve und 2k-Prognose.** Zeige die beste Leistung von 10 s bis 60 min, dazu Critical Power und eine 2k-Zielzeit mit Spanne. Die Daten dafür gibt es schon: das Schwellenprofil (b = 0,15) und die Bestwerte aus den Fahrten. Das ist die Zahl, mit der ein Ruderer denkt.
2. **Gleiche Einheit über die Zeit, Wiederholung für Wiederholung.** Die Trainingsseite passt sich dem Typ der Einheit an. Bei Intervallen zeigt sie eine Tabelle je Wiederholung (Watt, /500 m, Schlagzahl, Spitzenpuls, Abfall von der ersten zur letzten) und daneben die letzten 3–5 Male desselben Programms. Bei Grundlage zeigt sie die Entkopplung wie jetzt.
3. **Belastung und Form nur ehrlich, also mit allen Einheiten.** Ich trainiere auch auf dem Wasser. Sieht die App nur das Erg, sind Fitness, Ermüdung und Form falsch, und die Zahl „Form −9“ führt mich in die Irre. Deshalb Wassereinheiten und andere Sportarten aus Apple Health übernehmen; ohne Wattmessung zählt die Belastung nach Puls (TRIMP oder Puls-Belastungspunkte). Fehlen Daten, sagt die Karte das, statt still zu rechnen. Dazu kommt die Rampenrate (Fitness pro Woche).
4. **Intensitätsverteilung in 3 Zonen, nach Leistung und nach Ziel der Einheit.** Die Woche wird in locker / mittel / hart aufgeteilt, und eine Polarisierungszahl steht daneben. Bei Intervallen hinkt der Puls hinterher; Zeit in Pulszonen unterschätzt dann den harten Anteil. Seiler & Tønnessen ordnen Intervalleinheiten deshalb nach Spitzenpuls je Wiederholung bzw. nach dem Ziel der Einheit ein (Fundus 1090). Die Namen der Zonen müssen überall gleich sein.
5. **„Meter pro Schlag“ nicht als Technik verkaufen.** Am Concept2 ist die Strecke aus der Leistung berechnet. Bei gleicher Schlagzahl ist m/Schlag deshalb nur eine andere Schreibweise für Watt, und den Drag Factor gleicht der PM5 heraus. „Schlag wirkt besser“ behauptet mehr, als die Daten hergeben. Ersetzen durch ein Schlagzahl-Tempo-Profil über die Fahrten. Den Drag Factor je Fahrt anzeigen, weil er das Gefühl und die Schlagzahl verändert.

## Befund

| # | Element | Urteil | Begründung |
|---|---|---|---|
| 1 | Belastungspunkte je Fahrt (h × IF² × 100) | **behalten** | Bekannt aus TrainingPeaks (TSS) und nützlich als Währung. Die Zahl braucht aber Kontext: „58 – wie Plan“ oder „+30 % über Plan“. |
| 2 | Intensität zur Schwelle (IF) | **behalten**, kleiner | Steht ohnehin im Untertitel der Kachel (76 %). Keine eigene Kachel nötig. |
| 3 | Gewichtete Leistung | **ändern** | Bei gleichmässigen Erg-Fahrten fast gleich dem Schnitt. Nur bei Intervallen und Fahrtspiel zeigen. |
| 4 | „Effizienz 0,69 W pro Herzschlag“ | **ändern** | Falsch benannt: 92 W / 134 /min sind **Watt je Pulsschlag pro Minute** (W/bpm). Pro Herzschlag wären es ~41 J. Im Verlauf nur vergleichbare Fahrten zeigen (gleiche Leistungszone, ≥ 20 min, kein Intervall) und ein Rauschband einzeichnen. Sonst ist „+9 % in 3 Monaten“ nicht von Tagesform, Hitze, Koffein oder Schlaf zu unterscheiden. |
| 5 | Aerobe Entkopplung | **behalten** | Beste Grundlagenzahl, Schwellen < 5 % / 5–10 % / > 10 % nach Friel (Fundus 1004). Gilt aber nur für Fahrten ohne Pause und mit konstanter Leistung; sonst „nicht auswertbar“. Mockup-Zahl prüfen: 0,70/0,67 ergibt 4,5 %, nicht 3,9 %. |
| 6 | Grafik Leistung und Puls | **behalten** | Gut. Bei Intervallen die Wiederholungen beschriften. Watt auf der Achse links, /500 m als Zweitachse. |
| 7 | Zeit in Zonen (Puls + Leistung, je eigene Namen) | **ändern** | Zwei Balken mit verschiedenen Namen („Zone 2“ und „Grundlage“) verwirren. Eine Zonenfamilie (UT2/UT1/AT/TR wie im Rudern üblich) für beide verwenden und dazu „Ziel erreicht ja/nein“. |
| 8 | Meter pro Schlag je Schlagzahlklasse | **ändern** | Siehe Top 5, Punkt 5. Wenn behalten, dann als „Watt pro Schlag (J)“ bezeichnen, ohne Technikversprechen. Technische Effizienz misst ohne Kraftkurve niemand seriös. |
| 9 | Gleichmässigkeit (Schwankung, Einteilung) | **ändern** | „2. vs. 1. Hälfte“ ist bei Tests und Zeitfahren wichtig, bei Grundlage nebensächlich. Ins Feld „Einteilung“ verschieben und je 500 m als Balken zeigen, so wie ErgData es macht. |
| 10 | Erholungspuls | **ändern** | Nur standardisiert sinnvoll: 60 s nach dem Ende eines harten Abschnitts oder nach dem Test. Aus einer zufälligen Pause gemessen ist der Wert nicht vergleichbar. |
| 11 | Kasten „Nicht berechnet“ | **weg** | Herzratenvariabilität ohne Schlagabstände ist ohnehin Rauschen. Den Hinweis einmal im ⓘ geben, nicht auf jeder Fahrt. |
| 12 | Fitness / Ermüdung / Form | **behalten, ergänzen** | Siehe Top 5, Punkt 3. Mockup-Zahl: 37 − 47 = −10, nicht −9. Die Form-Werte in Worten deuten (frisch, normal, sehr müde) und mit Rampenrate. |
| 13 | Entkopplung im Verlauf | **behalten** | Gut, mit Schwelle 5 %. Punkte nach Dauer einfärben (60 vs. 90 min ist nicht dasselbe). |
| 14 | Bestwerte | **ändern** | Ja zu den Concept2-Standards (500 m, 1k, 2k, 5k, 6k, 10k, HM, M, 1/4/30/60 min) als Rangliste, wie im Logbook. Nein zu „höchste Effizienz“ und „höchste Belastung“ als Bestwert: Spielerei. Mockup-Daten widersprechen sich: „Beste 20 min 131 W · 29.11.“ fällt auf den Tag einer 92-W-Grundlage. |
| 15 | Belastung und Zonen je Woche | **ändern** | Der Titel sagt „Belastung“, gezeigt werden Minuten, und eine y-Achse fehlt. Zwei Ansichten (Minuten nach Zone, Belastungspunkte) oder eine Linie für die Punkte über den Balken. „79 % locker“ als Polarisierungszahl hervorheben. |
| 16 | **Leistungskurve und Critical Power** | **neu** | Mit Sekundendaten problemlos machbar. Die Kurve zeigt ehrlich an, wenn die Werte nicht aus Maximalversuchen stammen („geschätzt, letzter harter Test vor 41 Tagen“). Für CP in der Ruderpraxis gibt es den 3-min-All-out (Cheng et al. 2012, SPEC). |
| 17 | **2k-Prognose mit Spanne** | **neu** | Aus der Kurve und dem Potenzgesetz bzw. Paul's Law. Der 2000-m-Test ist sehr reliabel: Variationskoeffizient 2 % der Leistung (Fundus 1072), deshalb Spanne statt Sekunde. |
| 18 | **Intervallvergleich und gleiche Einheiten** | **neu** | Machbar, weil die Phasen aus dem Programm bekannt sind. Die wichtigste Antwort auf „Werde ich besser?“. |
| 19 | **Plan gegen Ist** | **neu** | „War die Einheit zu hart?“ beantwortet ein Soll-Ist-Vergleich je Phase (Watt, Schlagzahl, Puls) plus die Anstrengung 1–10 gegen die Belastungspunkte. Gibt es beides in der App, sie verknüpft es aber nicht. |
| 20 | **Bereitschaft für den Test** | **neu** | Eine Karte: Form im Zielbereich, letzte harte Einheit vor ≥ 3 Tagen, Prognose gegen die bisherige Bestzeit. Dazu ein Satz: „Bereit – Prognose 7:18–7:24, Bestzeit 7:21.“ |

## Rudern-spezifische Fallen

- **Watt gegen Tempo:** Watt hängt mit der dritten Potenz am Tempo (W = 2,80 / (s/m)³, SPEC). Mittelwerte und Trends deshalb in Watt rechnen und Tempo nur anzeigen. Fortschritt in % Watt angeben, nicht in Sekunden: 1 s/500 m bei 2:00 sind etwa 2,5 % Watt, bei 1:40 etwa 3 %.
- **Drag Factor:** Er ändert die Watt nicht, wohl aber die Schlagzahl bei gleichem Gefühl und damit m/Schlag. Je Fahrt speichern (der PM5 liefert ihn, `RowingSnapshot.dragFactor`) und Vergleiche bei Unterschieden über ±15 markieren.
- **Wasser gegen Erg:** Tempo auf dem Wasser hängt von Boot, Wind und Strömung ab. Wassereinheiten fliessen nur über den Puls in Belastung und Zonen ein, nie in Watt-Trends oder Bestwerte.
- **Pulsverzug:** In kurzen Intervallen (< 2 min) erreicht der Puls die Zone nicht. Pulszonen allein unterschätzen dann den harten Anteil (siehe Top 5, Punkt 4).
- **Polarisierung ist kein Wunderrezept:** Bei nationalen Elite-Ruderern war ein polarisiertes Programm über 11 Wochen nicht besser als ein pyramidales (Fundus 1052). Die Zahl informiert also, sie bewertet nicht. Rote Ampeln bei „nur 72 % locker“ gibt es deshalb keine.

## Vorschläge für v2

**Ebene 1, Trainingsseite (eine Bildschirmhöhe):** Urteil in einem Satz („Plan erfüllt, 3 % über Soll, Puls stabil“). Darunter drei Kacheln: Belastung mit Plan, Hauptzahl je Typ (Grundlage: Entkopplung; Intervall: Abfall erste → letzte Wiederholung; Test: Ergebnis und neue Schwelle) und Vergleich mit dem letzten Mal desselben Programms. Darunter die Grafik.
**Ebene 2 (aufklappen):** Tabelle der Wiederholungen, Zonen, Einteilung je 500 m, Schlagzahl-Tempo-Punkte, Drag Factor, Erholungspuls (nur standardisiert).

**Ebene 1, Verlauf:** 2k-Prognose mit Spanne und Bereitschaft; Leistungskurve (90 Tage gegen Saisonbest); Form mit Rampenrate; Woche mit Polarisierungszahl.
**Ebene 2:** Effizienz und Entkopplung in der Grundlage (gefiltert, mit Rauschband), gleiche Einheiten im Vergleich, Schlagzahl-Tempo-Profil, Rangliste der Bestwerte.

**Vor dem Bau korrigieren:** Einheit „W pro Herzschlag“ ändern; die Mockup-Zahlen stimmig machen (Form, Entkopplung, Bestwert 20 min gegen Schwelle 121 W: 0,95 × 131 W ≈ 124 W); eine Zonenfamilie; y-Achse am Wochenchart.

## Quellen

Zotero (`zrag`) war während der Prüfung blockiert (Zeitüberschreitung). Die Belege stammen aus Fundus, Projekt `rowcoach`, Status ungeprüft.
- Fundus 1090, 1035: Seiler & Tønnessen (2009), *Sportscience* 13:32–53, https://sportsci.org/2009/ss.htm
- Fundus 1052: Treff et al. (2017), *Front Physiol*, https://doi.org/10.3389/fphys.2017.00515
- Fundus 1004: Friel, TrainingPeaks, „Aerobic Endurance and Decoupling“, https://www.trainingpeaks.com/learn/articles/aerobic-endurance-and-decoupling/
- Fundus 1072: Schabort et al. (1999), *J Sports Sci* 17:627–632, https://doi.org/10.1080/026404199365650
- Cheng et al. (2012), *Eur J Appl Physiol* 112:1251–1260, https://doi.org/10.1007/s00421-011-2081-2 (über `docs/schwelle/RECHERCHE.md`)
- Paul's Law und die Watt-Tempo-Formel: `docs/schwelle/RECHERCHE.md`, `SPEC.md`

## Runde 2 (v2)

Geprüft: `design/metriken/v2/` (a1-grundlage, a2-intervalle, b-verlauf, iPad).

**Urteil: Die drei Fragen sind jetzt beantwortet, und das ist ein grosser Schritt.**
- **Wo stehe ich?** Leistungskurve gegen das Vorjahr und die 2k-Prognose mit Spanne beantworten das.
- **Werde ich schneller?** Die Tabelle je Wiederholung, „dieselbe Einheit, die letzten 3 Male“ und die Leistung je Herzschlag in Joule (jetzt richtig benannt) beantworten das.
- **Bin ich frisch?** Die Karte „Bereit für den Test?“ mit Frische, Ermüdung und Rampenrate beantwortet das.

Die Seite passt sich dem Typ der Einheit an, der Drag Factor steht da, „Meter pro Schlag“ ist weg. Gut.

**Muss vor dem Bau korrigiert werden:**
1. **Tempo passt nicht zu den Watt** (W = 2,80/(s/m)³).
   - Intervalle: 148 W sind etwa 2:13/500 m, nicht 2:00,8. Die Spalte /500 m und die Zeile „26–27/min · 2:01“ gehören zu etwa 200 W.
   - Grundlage: 84 W sind etwa 2:41, nicht 2:24 (10 980 m in 60 min ergeben 2:44).
   - Eine Ruderin sieht das sofort, und die ganze Seite verliert ihr Vertrauen. Watt und Tempo im Generator aus einer einzigen Formel rechnen.
2. **Die Prognose passt nicht zur Kurve.** 8:55 über 2000 m verlangen etwa 146 W, die Kurve zeigt bei etwa 9 min rund 133 W (das wären 9:12). Die Prognose muss aus der gezeigten Kurve folgen, und der 2000-m-Marker gehört an die Dauer der Prognose.
3. **Wasser fehlt weiterhin.** „Zählt nur Fahrten auf dem Rudergerät“ ist ehrlich, macht die Karte aber für jemanden falsch, der 2–3× pro Woche im Boot sitzt. Die Ermüdung wird unterschätzt, und dann steht „frisch“ zu früh da. Pflicht: Einheiten aus Apple Health übernehmen, ohne Watt bewertet nach Puls. Bis dahin auf der Karte zeigen, wie viele Einheiten fehlen (z. B. „2 Einheiten aus Health nicht gezählt“).
4. **Kurve mit Herkunft.** Je Punkt oder für die ganze Kurve angeben, ob der Wert aus einem Maximalversuch stammt und wie alt er ist („letzter harter Test vor 41 Tagen“). Sonst wirkt eine Prognose aus Grundlagenfahrten genauer, als sie ist.
5. **Die Woche in 3 Zonen klar benennen.** Die Balken zeigen Punkte, die Angabe „78 % locker“ muss aber nach **Zeit** gerechnet sein, sonst ist sie keine 80/20-Zahl. Das im Text sagen. „Das sich für Ausdauer bewährt hat“ ersetzen durch eine neutrale Aussage, denn polarisiert war bei Ruderern nicht besser als pyramidal (Fundus 1052).

**Wünschenswert (nicht nötig für den Bau):**
- Bei „dieselbe Einheit“ auch den Puls bei gleicher Leistung zeigen: gleiche Watt bei weniger Puls ist ebenfalls Fortschritt.
- Ein Rauschband im Effizienztrend.
- Einordnung zusätzlich gegen die Concept2-Rangliste nach Alter und Gewicht. Ruderer kennen diesen Massstab besser als Bevölkerungsnormen.
