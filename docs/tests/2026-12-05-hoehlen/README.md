# Simulatortest Höhlenstrecken – 05.12.2026

Stand: `b427fe1` (Höhlen-Kennzeichen und Filter). Debug-Build für den Simulator (Xcode, Mac), Höhlen mit
`install_courses.py lichtergrotte kristallgrotte --all-qualities` ins Bundle (USDZ von der Spark), dazu die
17 Standardstrecken aus Build 9. Ton aus (gesprochene Ansagen und Countdown-Ton deaktiviert).

Geräte: iPhone 17 Pro (iOS 26.5, Qualität auto → standard, weil der Simulator kein apple7 meldet) und
iPad Pro 13" M5 (Qualität `hoch`, Kristallgrotte, danach kurz `standard`). Demo-Tempo 2:05/500 m.
Dateinamen: Strecke + tatsächlicher Meterstand laut HUD.

## Test A – Streckenauswahl

| Punkt | Befund |
|---|---|
| Schild „Höhle“ unten links (Berg-Symbol) | ✅ beide Höhlenkacheln, Gewässerkacheln ohne Schild |
| Filter „Alle Arten“ → Gewässer/Höhlen | ✅ „Höhlen“ zeigt genau die zwei Höhlen (Gruppe „Weitere Strecken“, 2 Strecken) |
| Filter zurücksetzen (x-Knopf) | ✅ setzt auf „Alle Arten“ zurück |
| EN | ⚠️ „Cave“, „All types“, „Caves“ korrekt – aber **„Water“ statt „Open water“** |
| DE | ✅ „Höhle“, „Alle Arten“, „Gewässer“, „Höhlen“ |

Nebenbefunde: Die Kachel der Lichtergrotte zeigt die Minimap mit blauen Seitenbalken (Bild schmaler als die
Kachel); auf der Detailseite ist die Route oben abgeschnitten. Kacheln zeigen die Minimap, nicht die
`preview-standard-*.jpg`.

Screenshots: `A-iphone-en-filtermenue`, `A-iphone-en-filter-hoehlen`, `A-iphone-de-filtermenue`, `A-iphone-de-kacheln-hoehlen`.

## Test B – Lichtergrotte (iPhone, standard)

Freie Fahrt ohne Rudergerät → Hinweis „Kein Rudergerät verbunden“ → „Demo starten“ ✅. Ganze Strecke
7200 m in 29:59 gefahren, Wende bei 3600 m („Wende – Halbzeit, zurück zum Start“) und Rückweg ohne Fehler,
Zielbildschirm „Ziel erreicht“, Demofahrt nicht in Apple Health ✅.

| Frage | Befund |
|---|---|
| Hell genug in der Höhle? | ✅ Gänge, Eingangshalle, Kathedrale, Canyon gut ausgeleuchtet, Fahrweg klar erkennbar; Glühwürmchensee bewusst dunkel, aber Ufer/Gang sichtbar. Nicht überbelichtet, eher flach (Log: „Höhle: 81 Materialien unbeleuchtet“). |
| Wasser durchsichtig mit Grund? | **Höhle:** ✅ türkis, Grund mit Steinen/Stalagmiten sichtbar, Kaustiken. **Tageslicht (Schlucht 0–480 m, Dschungel ab 2850 m):** ❌ undurchsichtig blaugrau, Steine ragen wie aus einer grauen Fläche. |
| Übergang am Eingang (~480–520 m) | ❌ Licht weich, aber das Wasser springt: grau → kurz weiss/überbelichtet (481 m) → türkis. Das Portal wirkt von aussen wie ein flacher, rechteckiger Kasten mit Steintextur (446 m). |
| Übergang am Ausgang (~2750–2875 m) | ❌ Licht weich (über ~70 m), Wasser wieder in Stufen türkis → weiss → grau. Draussen tragen die dunklen Wandplatten weisse Punkte (sieht aus wie Glühwürmchen-Material ausserhalb der Höhle). |
| Boot in der Höhle zu hell? | ✅ meist passend; im dunklen Glühwürmchensee wirkt der Ruderer etwas hell. |
| Texturen | ⚠️ Höhlenwände ok; Wasser leicht verwaschen. Glühwürmchen nah an der Kamera als kleine Rechtecke. Wasserfall am Ende (3548 m) und Portal: flache Kästen mit niedrig aufgelöster Steintextur. |
| Szenenbild draussen | ❌ Schlucht- und Dschungelwände erscheinen als schwebende, überhängende dunkle Platten, unter denen der Himmel durchscheint; graue Felskegel freistehend; die „Dschungelschlucht“ wirkt wie offene Wasserfläche bis zum Horizont. |
| Farbige Lichter Kathedrale | ⚠️ Bei 1425 m nur warmweiss; auf dem Rückweg (5863 m ≙ 1337 m) violett-rosa Licht sichtbar – die farbigen Lichter liegen also knapp vor 1400 m. |
| Verkehr | ⚠️ In der Höhle fahren andere Ruderer; Log meldet „Verkehr an: lichtergrotte … Schiffe: motorboot, segelboot“, ein Segelboot ist in der Dschungelschlucht zu sehen. Vermutlich für Höhlen abschalten. |

Leistung (Simulator, nur grob): Szene ~4 s nach „Demo starten“ fertig (12:20:00 → „Aufbau fertig“ 12:20:04).
Speicher (RSS des Prozesses, ohne GPU-Anteil): 125–342 MB, Spitze direkt nach dem Laden. Kein sichtbares
Ruckeln in den Screenshots; Bildrate im Simulator nicht aussagekräftig.

## Test C – Kristallgrotte (iPad, hoch und standard)

Start per `-demoCourse kristallgrotte`. Eine Runde 2400 m in 10:00, dann „Ziel erreicht“ ✅.

| Punkt | Befund |
|---|---|
| ~100 Kristallhalle (128 m) | ✅ hell, klares Wasser; Kristalle als solche nicht erkennbar (Stalagmiten/Stalaktiten) |
| ~300 Doline (237–306 m) | ❌ Wände flache graue Kästen, darüber schwebende Platten; Wasser in der Doline **hoch**: grau undurchsichtig, **standard**: hell-türkis, fast überbelichtet. Harte Wasserkante beim Ein-/Ausfahren (332 m). |
| ~1000 Kristallsee (1040 m) | ✅ Lichtpunkte an der Decke, klares türkises Wasser, rötlich beleuchteter Abschnitt dahinter |
| ~1700 Orgelpfeifen (1751 m) | ⚠️ nur Gang zu sehen, keine Orgelpfeifen erkennbar (evtl. etwas früher/später) |
| Rundenwechsel 2400/0 | ✅ Anfahrt auf den Start ohne Naht/Sprung im Bild (2373 m). ⚠️ Die freie Fahrt endet nach einer Runde – den Übergang 2400 → 0 in Fahrt konnte ich so nicht sehen. |
| Qualitätsstufen | hoch: 79 Materialien, standard: 52 (Log „Höhle: … unbeleuchtet“), beide ~4 s Ladezeit; Speicher-RSS ~130–140 MB |

## Log und Build

- Build: ✅ ohne Fehler; dieselben 5 Warnungen wie Build 9 (AdvancedMetricsView:83, MetricsTrendView:13,
  DeviceManager:183/196, RaceImpostors:62), nichts in den geänderten Dateien.
- Konsole: keine Abstürze, keine Fehler der App selbst. Systemmeldungen (in allen Läufen gleich):
  `default-binaryarchive.metallib` fehlt, `engine:throttleGhosted.rematerial parse failed`,
  `TBB Global TLS count is not == 1`, CoreBluetooth API MISUSE (Bluetooth im Simulator aus).
  Keine RealityKit-Warnungen zu den Höhlenszenen.
