# Höhlenwelten (fiktiv)

Falk 03.12.2026: erfundene, ausgeleuchtete Flusshöhlen als Abwechslung im Ruderprogramm. Keine echten Vermessungsdaten
(berühmte Bootshöhlen haben keine frei nutzbaren 3D-Daten, siehe Fundus fact 2576); die Szenen entstehen vollständig
aus einer Gebietsdatei mit `tools/coursebuilder/cave.py`.

## Strecken
| id | Form | Länge | Inhalt |
|---|---|---|---|
| `lichtergrotte` | Durchfahrt, hin und zurück | 3,6 km | Kalkschlucht im Tageslicht → Höhlenmund → Eingangshalle, Gang, Kathedrale, Canyon, Glühwürmchensee, Ausgangshalle → Dschungelschlucht bis zum Wasserfall |
| `kristallgrotte` | Rundkurs (geschlossene Höhle) | 2,4 km | weisse Sinterhallen, Doline mit Himmel und Bäumen, 6 m tiefer klarer See, Orgelpfeifen |

## Bauen
```
cd tools/coursebuilder
flock /tmp/rowcoach-heavy.lock .venv/bin/python cave.py areas/<id>.json [--quality=standard]
```
Ergebnis unter `courses/<id>/` (scene-standard.usdz, scene-hoch.usdz, course.json, water_tint*, minimap, overview,
Vorschaubilder); danach wie jede Strecke `install_courses.py` bzw. `publish_catalog.py`. Rechenzeit auf der Spark
etwa 5–15 min je Stufe (CPU).

## Gebietsdatei (Feld `cave`)
- `one_way_m`, `back_m`, `end_m`; `path.waves` (Kurs aus Sinuswellen) oder `path.loop: true` mit `lobes` (Rundkurs).
- `zones`: Abschnitte `from`/`to` (m) mit Breite `w`, Höhe `h`, Deckenform `p_top`, Fahrrinne `channel` + Ufer
  `bank_h`, Rauheit `rough`, Strahler (`lamp_*`), Tropfsteine (`stalactites`, `stalagmites`, `columns`),
  `glowworms`, Wassertiefe `depth`, Steine `floor_rocks`, versunkene Tropfsteine `sunken`, Farbakzente `accents`.
  `open: 1` = Schlucht unter freiem Himmel (Felskante `rim`, `rim_rise`, Bäume `trees`, Karsttürme `towers`); am
  Übergang baut `portal_faces` die Felswand mit dem Höhlenmund.
- `water`: `clarity` (0 trüb … 0,9 klar), `absorb`/`inscatter` je Meter, `caustics`, Unterwasserstrahler.
- `daylight`: Sonne (`sun_az`, `sun_el`, Farbe) und Himmel für offene Abschnitte (Schatten der Felskanten im
  Querschnitt gerechnet).

## App
- course.json `"setting": "cave"`: Materialien der Szene unbeleuchtet (Licht steckt in den Texturen).
- `"water_clarity"`: Wasser halbdurchsichtig (`SceneEnvironment.waterOpacity`), der gebaute Grund scheint durch.
- `"cave_spans"`: Abschnitte unter der Erde; draussen Sonne/Himmel nach Einstellung, drinnen Höhlenlicht – der
  Controller blendet Licht auf Boot/Figur und Wasser über ~60 m (`RowingSceneController.updateCaveLight`).
  Ohne `cave_spans` liegt die ganze Strecke in der Höhle (`SceneEnvironment.cave`).
- Noch nicht im Katalog: ältere Builds (≤ 8) kennen die Felder nicht und würden die Höhlen falsch beleuchten.
