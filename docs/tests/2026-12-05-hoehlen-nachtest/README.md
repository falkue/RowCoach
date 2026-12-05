# Nachtest Höhlen – 05.12.2026

Getesteter Stand: `main` @ ca98538 (Debug-Build Simulator, Höhlen-USDZ von der Spark per `install_courses.py lichtergrotte kristallgrotte --all-qualities`).

| Gerät | Strecke | Qualität | Fahrt |
|---|---|---|---|
| iPhone 17 Pro (Sim, iOS 26) | Lichtergrotte | standard | Hinfahrt 0–3245 m, `-demoCourse lichtergrotte`, 2:05/500 m |
| iPad Pro 13" M5 (Sim) | Kristallgrotte | hoch | eine Runde 0–2400 m |

Ton stumm (`training.spokenCues`/`training.countdownSound` = NO). Screenshots alle 6 s (iPhone) bzw. 8 s (iPad); Dateinamen tragen den HUD-Meterwert.

## Befunde je Punkt

**1. Schluchtwände / Plateau / schwebende Platten** – ✅ weitgehend behoben
- Lichtergrotte 0–480 m und ab 2850 m: Wände mit Felstextur, Plateau mit Bäumen, keine schwebenden Platten (`0151m`, `2854m`, `2907m`, `3245m`).
- Kristallgrotte Doline 260–340 m: Wände texturiert, Bäume oben (`0274m`).
- ⚠️ Rest: hinter/über dem Dolinenportal bleibt eine flache, graue Rückwand ohne Textur sichtbar (`0274m`, `0314m`).

**2. Wasser aussen** – ✅ behoben, ein Rest
- Helltürkis und transparent, Steinbett sichtbar (`0151m`, `2907m`).
- Einfahrt 431–565 m: weicher Übergang, kein weisser Blitz (`0431m`…`0565m`).
- Ausfahrt 2748–2907 m: weicher Lichtübergang, Wasser teal → helltürkis, kein Blitz (`2748m`…`2907m`).
- ⚠️ Doline-Ausfahrt (314 m): die Kante zwischen hellem und dunklem Wasser ist schwächer, aber noch sichtbar (`0314m`).
- Beobachtung: bei 3245 m wirkt das Wasser eher milchig-hell als türkis (`3245m`) – evtl. Blickwinkel/Himmelreflex, nur zur Info.

**3. Kein Verkehr in Höhlen** – ✅
- Log beider Geräte: „Verkehr aus (Höhlenstrecke)“; keine Boote gesehen.

**4. Kristalle / Orgelpfeifen** – ✅ mit einem Fehler
- Kristallcluster am Ufer bei 141 m und 1026 m (`0141m`, `1026m`).
- Orgelpfeifen bei 1521 m: Reihen hängender Röhren, rosa Licht (`1521m`).
- ❌ Kleine weisse Kristallsplitter schweben frei in der Luft vor den Wänden (deutlich bei 1521 m, vereinzelt bei 1026 m).

**5. Lichtergrotte** – teilweise
- ✅ Canyon ~1831 m mit Orgelpfeifen an der linken Wand (`1831m`).
- ⚠️ Glühwürmchen ~2233 m (iPhone standard): in der Ferne weich, nah an der Kamera aber noch unscharfe Quadrate (`2233m`).
- ⚠️ Kathedrale 1342–1488 m (Hinfahrt): überwiegend warmes Amber/Weiss, nur ein schwacher Rosa-Stich oben links; deutlich farbige Lichter auf der Hinfahrt nicht erkennbar (`1342m`, `1427m`, `1488m`).

**6. Streckenwahl** – ✅
- Höhlenkacheln zeigen ein Bild aus der Höhle; Lichtergrotte-Bild wirkt etwas unscharf.
- Filtertext EN „Open water“, DE „Offene Gewässer“ (`A-iphone-en…`, `A-iphone-de…`).

**7. Felswand über dem Höhleneingang** – ⚠️
- Um das Portal Felstextur, aber oben links über dem Portal sitzt noch ein glatter grauer Block (`0431m`, `0457m`).

**8. Performance**
- Szenenaufbau ~3 s nach Start (Lichtergrotte standard: Start 13:50:38 → „Aufbau fertig“ 13:50:41,4; iPad Kristall hoch: „Aufbau fertig“ 13:50:42,9).
- „Höhle: 81 Materialien unbeleuchtet“ (Licht standard), 79 (Kristall hoch).
- Speicher (RSS Simulatorprozess): Spitze iPhone 230 MB / iPad 265 MB in der Aufbauphase, danach im Mittel 138 MB / 157 MB, gegen Ende ~125–130 MB. Kein Anstieg über die Fahrt.
- Log-Fehler: nur Systemrauschen (CoreBluetooth XPC, `default-binaryarchive.metallib`, `throttleGhosted.rematerial`, TBB TLS count) – keine App-Fehler, kein Absturz.
- Hinweis: Simulator auf Apple Silicon; Aussage über ältere iPads (A12/A13) damit nicht möglich.

## Offene Punkte (Priorität)
1. Schwebende Kristallsplitter (Kristallgrotte 1521 m, auch 1026 m).
2. Graue Rückwand hinter dem Dolinenportal + grauer Block über dem Lichtergrotte-Portal.
3. Farbige Kathedralenlichter auf der Hinfahrt kaum sichtbar.
4. Glühwürmchen nah an der Kamera noch quadratisch.
5. Restkante Wasser an der Doline-Ausfahrt.
