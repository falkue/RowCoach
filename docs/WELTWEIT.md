# Strecken weltweit: Gebiete ausserhalb der Schweiz und Deutschlands

Stand: 30.11.2026. Werkzeuge unter `tools/coursebuilder` (venv `.venv`). Die Einzelheiten stehen in den Docstrings von
`geofetch.py`, `fetch_world.py`, `buildings_footprints.py` und `synth_ortho.py`.

## 1. Koordinatensystem

Jedes neue Gebiet rechnet in einem **UTM-System in Metern** (Feld `"crs"` der Gebietsdatei). Die Felder `core_lv95`,
`far_lv95`, `via_lv95` usw. heissen aus Kompatibilität so, ihre Werte stehen immer in diesem System.

| Region | System | EPSG |
|---|---|---|
| Europa (auch Grossbritannien, Norwegen, Frankreich, Polen, Österreich) | ETRS89 / UTM Zone 28–38 N | 25828–25838 (z. B. 25830 Oxford, 25831 Paris, 25832 Hamburg/Oslo, 25833 Berlin) |
| Japan | JGD2011 / UTM Zone 51–55 N | 6688–6692 (Tokio 6691, Kyōto/Ōtsu 6690) |
| Südamerika (Brasilien, Argentinien, Peru) | SIRGAS 2000 / UTM | 31965–31976 (11–22 N), 31977–31985 (17–25 S; Rio 31983, Tigre und Encontro das Águas 31981, Anavilhanas 31980, Iquitos 31978) |
| Nordamerika (USA, Kanada) | NAD83 / UTM Zone 1–23 N | 26901–26923 (Boston 26919, St. Catharines 26917, Vancouver/Victoria 26910) |
| Island (ETRS89 / UTM 27N gibt es nicht; ISN2016 kennt die App nicht) | WGS84 / UTM Zone 27/28 N | 32627 (Reykjavík, Þingvellir), 32628 (Osten) |
| Neuseeland (NZGD2000/NZTM 2193 kennt die App nicht) | WGS84 / UTM Zone 59/60 S | 32759 (Queenstown), 32760 (Karāpiro) |
| Australien (GDA2020/MGA 7855–7856 kennt die App nicht) | WGS84 / UTM Zone 49–56 S | 32756 (Sydney) |
| sonst | WGS84 / UTM | 326zz (Nord), 327zz (Süd) |

Die Zone folgt aus der Länge: `zone = floor((lon + 180) / 6) + 1`. Daten in anderen Systemen (British National Grid
27700, Lambert-93 2154, JGD2011 geographisch 6697 von PLATEAU, Web-Mercator-Kacheln, WGS84) rechnet `geofetch.py`
beim Holen um. Fehlende PROJ-Gitter (z. B. OSTN15 für 27700) lädt `ensure_proj_grids()` von cdn.proj.org; ohne sie
liegen britische Daten bis 2 m neben OpenStreetMap.

Die App (`RowCoachKit/Route.swift`, `GeoProjection`/`UTMProjection`) kennt alle diese Systeme, auch die Südhalbkugel
(Falscher Hochwert 10 000 000 m); Tests gegen PROJ in `UTMProjectionTests`. LV95 (2056) bleibt für die Schweiz.

## 2. Ablauf für ein neues Gebiet

```
cd tools/coursebuilder
.venv/bin/python fetch_world.py      areas/<id>.json        # Höhen, Sentinel-2, OSM, Gebäudeumrisse
.venv/bin/python synth_ortho.py      areas/<id>.json        # nur ohne offenes Luftbild ("ortho": synthetic)
.venv/bin/python prepare.py          areas/<id>.json
.venv/bin/python routes.py           areas/<id>.json
.venv/bin/python buildings_footprints.py areas/<id>.json    # statt buildings.py, wenn es kein LoD2 gibt
.venv/bin/python fetch_world.py      areas/<id>.json --trees-inputs
.venv/bin/python trees.py            areas/<id>.json standard
.venv/bin/python bake.py             areas/<id>.json standard --device cuda   # GPU über die Warteschlange
.venv/bin/python bridges.py          areas/<id>.json          # nur mit "bridges"
.venv/bin/python export.py           areas/<id>.json standard
.venv/bin/python minimap.py          areas/<id>.json
.venv/bin/python lanes.py            areas/<id>.json
./run_preview.sh <id> standard <route-id> --checks
python3 check_core_margin.py                     # Bahn ≥ 2 × far_step_m vom Kernrand (je Stufe)
python3 publish_catalog.py && python3 install_courses.py
```

Schritte für einen Länder-Agenten:
1. Gewässer und Strecke wählen; Zone bestimmen, `crs` nach der Tabelle oben.
2. `areas/<id>.json` anlegen (Vorlage `areas/oxford-isis.json`): `country` (ISO), `city`, `core_lv95` (Strecke + 600–800 m),
   `far_lv95` (± 5–7 km), `buildings_lv95`, `"water_source": "osm"`, `raster_dirs` (`alti_core: dgm`,
   `alti_far: dgm_far` oder `dgm`), `"buildings_source": "footprints"` falls kein LoD2, `trees`, `tree_mix`,
   `summer_grade`, `water_level_ref_lv95` (zwei Punkte im Wasser nahe der Strecke).
3. Block `fetch_world` mit den Quellen des Landes füllen (Typen `wcs`, `wcs10`, `cog`/`scheme`, `xyz`, `sentinel2`, `arcgis`, `arcgis_image`,
   `file`, `synthetic`; je Quelle `source` und `licence`). Neues Kachelschema → Funktion in `geofetch.TILE_SCHEMES`.
4. `fetch_world.py` laufen lassen; nennt es andere `copernicus_tiles`, diese in die Gebietsdatei übernehmen.
5. Nach `prepare.py` die Strecke festlegen. Schmale Flüsse: `via_lv95` entlang der Mittellinie (alle 30–40 m ein
   Punkt, `smooth_m` 60–80), `shape` `out_and_back`/`one_way`/`loop`; Brücken (`bridges`, `deck_from: dsm`) eintragen.
6. Pipeline durchlaufen lassen, die Vorschaubilder selbst ansehen, nachbessern.
7. `attribution` mit allen Quellen (Tabelle unten) und Datensatz in Fundus registrieren (`fundus.cli datasets add
   <data_dir> --reference --project rowcoach …`).

## 3. Helfer (`geofetch.py`)

- `http()`/`download()`: eine Verbindung je Server, Pause 0,3–1 s, Wiederholung mit 5–120 s Wartezeit, User-Agent
  `RowCoach-coursebuilder/0.2 (private research)`.
- `cog_read()`: COG über `/vsicurl/` mit WarpedVRT direkt ins Zielraster (nur die nötigen Blöcke).
- `wcs_tiles()`: WCS 2.0.1 in 1-km-Blöcken (Cache je Block), optional `SCALEFACTOR` für grobe Umgebungsraster.
- `xyz_read()`: XYZ-Kacheln (JPEG/PNG; Höhen mit `gsi_dem_png`, `terrarium`, `mapbox`) → Zielraster.
- `arcgis_features()`: FeatureServer/MapServer seitenweise (resultOffset, sonst Objekt-IDs).
- `s2_far()`: Sentinel-2 L2A (Earth Search), Szenen nach örtlicher SCL-Wolkenmaske, Mosaik, Tonwertkorrektur.
- `overpass()`, `copernicus_tiles()`, `log_source()` (fetch-log.json), `trees_inputs()` (chm.tif, ortho_core.tif).

## 4. Gebäude aus Grundrissen (`buildings_footprints.py`)

Gleiches npz-Format wie `buildings.py` (`buildings_fp_<E>-<N>.npz`); bake.py, trees.py und export.py laufen
unverändert. Höhe: Attribut (height, Geschosse, HAUTEUR, ALTURA …) → Oberflächen- minus Geländemodell (Perzentil im
geschrumpften Grundriss) → Voreinstellung je Art. Dach flach oder Satteldach (an das Oberflächenmodell angepasst,
Firstrichtung längs oder quer); Grundhöhe aus dem Geländemodell. Statistik in `build/<id>/buildings_fp_stats.json`.
Mit `"buildings_source": "footprints"` vereinfacht bake.py diese Gebäude nicht weiter (sonst Spitzen aus den
Satteldächern); `"wall_palette": [[r, g, b], …]` (0–1) setzt landestypische Fassadenfarben (Oxford: Kalkstein,
Backstein, heller Putz). Bei so kleinen Netzen rechnet bake.py auch auf der CPU in Sekunden (`--device cpu`).

## 5. Synthetisches Luftbild (`synth_ortho.py`)

Für Länder ohne offenes Orthofoto (Grossbritannien, Norwegen, Argentinien): 0,25 m je km-Kachel nach
`image_core/dop_<E>-<N>.tif`. Sentinel-2 als Grundfarbe, OSM-Flächen und -Wege als texturierte Schichten (Wiese,
Rasen, Wald, Gebüsch, Felder, Wohngebiet, Asphalt, Kies, Erdwege, Sand, Wasser, Gleise, Stege, Hecken), Dächer aus den
Grundrissen, Baumkronen und Schlagschatten aus dem Oberflächenmodell, Uferstreifen; Rauschen an Weltkoordinaten
verankert (nahtlos). Gebäude, die in OSM fehlen (hoch, glatt, > 40 m² im Oberflächenmodell), werden als graues
Dach statt als Baumkrone gezeichnet; bebaute Sentinel-Pixel in Wohngebieten werden zu Hofgrau statt rosa.

## 6. Quellen und Namensnennung

| Land | Höhe | Oberfläche | Luftbild | Gebäude | Namensnennung |
|---|---|---|---|---|---|
| Grossbritannien | EA LIDAR Composite DTM 1 m (WCS, 27700) | EA First Return DSM 1 m | keins offen → synthetisch (Sentinel-2 + OSM) | OSM-Umrisse + DSM-Höhe | „© Environment Agency copyright and/or database right <Jahr>“, OGL v3; Copernicus Sentinel; © OSM (ODbL) |
| Schottland (Loch Ness) | Copernicus GLO-30 (SRSP-LiDAR deckt Loch Ness nicht ab) | – | synthetisch (Sentinel-2 + OSM) | OSM-Umrisse, Voreinstellungshöhen | Copernicus; Copernicus Sentinel; © OSM (ODbL) |
| Norwegen | Kartverket Høydedata DTM1 1 m (COG 15 × 15 km, 25833), Umgebung auf 4 m | Kartverket DOM1 1 m | Norge i bilder nicht offen → synthetisch (Sentinel-2 + OSM) | OSM-Umrisse + DOM-Höhe | „© Kartverket“, CC BY 4.0, bearbeitet |
| Frankreich | IGN LiDAR HD MNT 1 m, Ersatz RGE ALTI (WMS-R, 2154); Umgebung RGE ALTI 4 m | LiDAR HD MNS 1 m | BD ORTHO 20 cm (WMS-R), Umgebung 2 m | BD TOPO V3 batiment (WFS), Höhe = altitude_maximale_toit − altitude_minimale_sol | „Source : IGN – BD ORTHO®, LiDAR HD, BD TOPO® (Jahr), Licence Ouverte Etalab 2.0, données modifiées“ |
| Japan | GSI DEM5A PNG z15 (Umgebung DEM10B z14) | – (kein offenes DSM) | GSI seamlessphoto z18 (0,4 m), Umgebung z16 | PLATEAU LoD1/LoD2 (6697), sonst GSI-Vektorkacheln building | „出典：国土地理院（地理院タイル）“; „出典：国土交通省 3D都市モデル（Project PLATEAU）<Stadt>（<Jahr>年度）“ |
| Polen | GUGiK NMT 1 m (WCS, 2180, PL-KRON86-NH), Umgebung auf 4 m | GUGiK NMPT 0,5 m (WCS, nur ASCII-Grid) | GUGiK Ortofotomapa HighResolution 20 cm (WMS, Achsfolge N, O), Umgebung StandardResolution 2 m | BDOT10k OT_BUBD_A je Powiat (GeoPackage), Höhe = NMPT − NMT | „Źródło: GUGiK (geoportal.gov.pl)“, Daten des PZGiK bez opłat (Art. 40a Abs. 2 Nr. 1 Pgik) |
| Österreich | BEV ALS-Höhenraster DTM 1 m (COG 50 × 50 km, 3035), Umgebung auf 4 m | BEV ALS DSM 1 m | basemap.at Orthofoto 30 cm (WMTS google3857 z19), Umgebung z16 | OSM-Umrisse + DSM-Höhe | „Datenquelle: BEV – Bundesamt für Eich- und Vermessungswesen …, CC BY 4.0, bearbeitet; Orthofoto: basemap.at, CC BY 4.0, bearbeitet“ |
| USA (Massachusetts) | USGS 3DEP 1-m-DEM (COG je 10 × 10 km, NAD83/UTM, NAVD88), Umgebung auf 4 m | aus der USGS-Lidar-Punktwolke (EPT, höchster Punkt je 1-m-Zelle) | MassGIS Frühjahr 2023 15 cm (Kacheldienst orthos2023, z19), Umgebung z16 | OSM-Umrisse + DSM-Höhe | „U.S. Geological Survey, 3DEP (public domain)“; „MassGIS (Bureau of Geographic Information)“ (erbeten) |
| Brasilien (Rio) | Copernicus GLO-30, im Stadtgebiet an die IPP-Grundhöhen geführt (`dem_ground_points`) | – | synthetisch (IPP-Luftbild Lizenz unklar, NICHT verwendet) | IPP Edificações 2013 (FeatureServer, ALTURA/BASE/TOPO, CC BY 4.0) | „Instituto Pereira Passos (IPP), Prefeitura da Cidade do Rio de Janeiro“, CC BY 4.0, bearbeitet |
| Argentinien (Tigre) | Copernicus GLO-30, eingeebnet (`dem_flatten`) | – | synthetisch | OSM-Umrisse + Microsoft Global ML Building Footprints (CDLA Permissive 2.0), Voreinstellung | Copernicus; © OSM; Microsoft |
| Island | ÍslandsDEM v1.0 10 m (GeoTIFF landesweit, ISN2016/Lambert 8088, auf 1 m interpoliert), Umgebung auf 5 m | – (kein offenes DSM) | synthetisch (LMÍ-Luftbild nicht offen) | OSM-Umrisse, Voreinstellungshöhen | „ÍslandsDEM v1.0, Náttúrufræðistofnun (vormals Landmælingar Íslands)“, CC BY 4.0, bearbeitet |
| Kanada | NRCan HRDEM Mosaic 1 m DTM (COG 500 × 500 km, EPSG:3979, CGVD2013), Umgebung auf 4 m | HRDEM Mosaic 1 m DSM | synthetisch (kein offenes Luftbild gefunden) | OSM-Umrisse + DSM-Höhe | „Natural Resources Canada, HRDEM (CanElevation) … Contains information licensed under the Open Government Licence – Canada“, bearbeitet |
| Italien (Lombardei) | Regione Lombardia DTM 5x5 (ed. 2015; ArcGIS ImageServer exportImage F32, EPSG:32632), Umgebung 5 m | – (kein offenes DSM) | synthetisch (AGEA-/TeA-Orthofotos nicht offen) | OSM-Umrisse, Voreinstellungshöhen | „Regione Lombardia – DTM 5x5 …, CC BY 4.0, bearbeitet“ |
| Italien (Toskana) | TINITALY 1.1 10 m (INGV, WCS, EPSG:32632; ganz Italien) | Regione Toscana DSM 2021 1 m (WMS float32-TIFF) | Regione Toscana Ortofoto 2024/2025 20 cm (WMS), Umgebung 2 m | OSM-Umrisse + DSM-Höhe | „Regione Toscana …, CC BY 4.0, bearbeitet“; TINITALY-Zitat (CC BY 4.0) |
| Italien (Latium) | TINITALY 1.1 10 m (WCS) | – | synthetisch (AGEA/CGR nicht offen) | OSM-Umrisse, Voreinstellungshöhen | TINITALY-Zitat; Copernicus; Sentinel-2; © OSM |
| Italien (Piemont) | Regione Piemonte DTM 5 m ICE 2009–2011 (WCS, EPSG:32632, Achsen mit CRS-URI); Umgebung TINITALY | – (DSM ICE nur als Download) | Regione Piemonte Ortofoto ICE 2010 (~0,4 m, mapproxy-WMS) mit Tonwertkorrektur `levels` | OSM-Umrisse, Voreinstellungshöhen | „Regione Piemonte – Ripresa aerea ICE 2009-2011 …, CC BY 4.0, bearbeitet“; TINITALY-Zitat |
| Slowenien | ARSO-Lidar 2014/15 DMR1 1 m (1-km-Blätter, D96/TM 3794, ASCII), Umgebung auf 4 m, Rest Copernicus | aus der ARSO-Punktwolke GKOT (LAZ, höchster Punkt je 1-m-Zelle) | GURS DOF025 25 cm (WMS, 3794), Umgebung DOF050 2 m | OSM-Umrisse + DSM-Höhe | „Lidarski podatki 2014/15, ARSO, MOP“ (frei nutzbar, veränderbar, mit Quellenangabe); „Geodetska uprava Republike Slovenije, DOF025/DOF050“, CC BY 4.0, bearbeitet |
| Tschechien | ČÚZK DMR 5G (Lidar 2009–2013, TIN; ArcGIS ImageServer exportImage F32, Server rechnet nach 25833 um), Umgebung 5 m | ČÚZK DMP 1G (Lidar, ImageServer) | ČÚZK Ortofoto ČR 25 cm (WMS, EPSG:32633), Umgebung 2 m | OSM-Umrisse + DSM-Höhe | „ČÚZK, 2026 – …“, CC BY 4.0, bearbeitet (mit Beschreibung der Bearbeitung) |
| Ungarn | Copernicus GLO-30, eingeebnet (Öffnung 70 m, Pest mit Obergrenze 107 m über `dem_flatten.caps`) | – (kein offenes DSM) | synthetisch (Lechner-Orthofotos nicht offen) | OSM-Umrisse (Geschosse bzw. Voreinstellung 12/20 m) | Copernicus; © OSM |
| Australien (NSW) | Geoscience Australia DEM 5 m aus LiDAR (WCS 1.0.0, GDA94 geographisch 4283, AHD) | – (kein offenes DSM abrufbar) | synthetisch (NSW Imagery Lizenz unklar, teils CC BY-ND) | OSM-Umrisse, Höhe aus Geschossen/Attributen, sonst Voreinstellung | „© Commonwealth of Australia (Geoscience Australia) 2025“, CC BY 4.0, bearbeitet |
| Neuseeland | LINZ New Zealand LiDAR 1m DEM (COG je NZTopo50-Blatt, s3://nz-elevation, 2193, NZVD2016), Umgebung auf 5 m | LINZ New Zealand LiDAR 1m DSM | LINZ-Luftbilder der Regionen/Städte 7,5–20 cm (COG je 1:5000-Kachel, s3://nz-imagery) | OSM-Umrisse (in NZ weitgehend aus LINZ Building Outlines) + DSM-Höhe | „Toitū Te Whenua Land Information New Zealand“ bzw. der Lizenzgeber der Befliegung (STAC-Collection), CC BY 4.0, bearbeitet |
| überall | Copernicus DEM GLO-30 (Umgebung, Lücken) | | Sentinel-2 L2A (Umgebung) | | „© DLR e.V. 2010–2014 und © Airbus Defence and Space GmbH 2014–2018 …“; „Contains modified Copernicus Sentinel data <Jahr>“ |

Hessen ist hier nur aus der Recherche übernommen und noch nicht mit `fetch_world.py` geprüft. Frankreich (Abschnitt 9),
Japan (Abschnitt 10), Polen (Abschnitt 11), Österreich (Abschnitt 12), USA (Abschnitt 13), Südamerika (Abschnitt 15),
Norwegen (Abschnitt 16), Island (Abschnitt 17), Kanada (Abschnitt 18), Italien (Abschnitt 25), Slowenien (Abschnitt 26),
Neuseeland (Abschnitt 27), Australien (Abschnitt 28), Tschechien (Abschnitt 29), Ungarn (Abschnitt 30) und Schottland (Abschnitt 31) sind geprüft.

## 7. Testgebiet Oxford (Isis)

`areas/oxford-isis.json`: Iffley Lock → Folly Bridge, 1839 m hin, 3677 m gesamt, EPSG:25830. EA DTM/DSM 1 m (WCS),
OSM-Umrisse mit DSM-Höhen (8283 Gebäude, 2239 Satteldächer aus dem DSM), synthetisches Luftbild 0,25 m, 5788 Bäume aus
DSM − DTM, Donnington Bridge (Deck aus dem DSM), Umgebung Copernicus GLO-30 + Sentinel-2 (19.06.2025). Fundus
dataset:847. Der Fluss ist 26–60 m breit: Hinweg 6 m rechts der Mitte, Rückfahrt 6 m links; lanes.py findet keine
Ruderer-Bahnen mit den üblichen und den engen Abständen; seit 27.11.2026 mit `VERY_NARROW_RULES`
(lanes.py, Ufer 1,5 m, eigene Bahn 4 m) eine offene Hasen-Linie 5,5 m rechts der Hinfahrt (drei Ausweichstellen; für die
Rückfahrt ist der Fluss an der engsten Stelle mit 22 m zu schmal). Nur `traffic` in course.json neu, Szene unverändert.

## 8. Bekannte Grenzen

- Synthetisches Luftbild: keine Autos, Boote, Markierungen, Beete; Felder und Gärten nur in Sentinel-2-Genauigkeit
  (10 m); Klassengrenzen folgen OSM (fehlt eine Fläche in OSM, zeigt sie die Sentinel-Farbe mit Wiesenstruktur).
- Gebäude aus Grundrissen: nur Flach- und Satteldächer, keine Gauben, Türme, Kuppeln; Fassaden einfarbig wie bei LoD2;
  Bäume über dem Grundriss können die Höhe aus dem Oberflächenmodell überschätzen.
- Ohne Oberflächenmodell (Copernicus-only-Gebiete) keine Bäume aus der Vegetationshöhe und Gebäudehöhen nur aus
  Attributen oder Voreinstellungen.
- Wasserhöhe: Lidar hat über Wasser oft Lücken; prepare.py nimmt den Median nahe `water_level_ref_lv95`.
- EA-WCS (Grossbritannien): langsam, einzelne Anfragen laufen in Zeitüberschreitungen (120 s, dann neuer Versuch),
  bei vielen Anfragen HTTP 429. Deshalb nur das Kerngebiet in 1 m holen (~25 Blöcke je Modell, 20–30 min) und die
  Umgebung aus Copernicus GLO-30 (`alti_far: dgm`); `dtm_far` mit `SCALEFACTOR` geht technisch, ist dort aber zu viel.
- Arbeitsspeicher: Die Spark teilt den Speicher mit vLLM (oft nur 2–3 GB frei). synth_ortho.py rechnet deshalb in
  Blöcken à 500 m (~1 GB); ein Kerngebiet von 20 km² braucht rund 50 min.

## 9. Frankreich (IGN Géoplateforme, EPSG:25831)

Quellentypen `wms` (Höhen und Luftbild, `geofetch.wms_tiles`) und `wfs` (Gebäude, `geofetch.wfs_features`); Vorlage
`areas/vaires-sur-marne.json`. Die Géoplateforme liefert GeoTIFFs mit kaputtem WKT (Datum „unknown“): `wms_tiles`
rechnet die Georeferenz aus der angefragten BBOX in EPSG:2154 und nimmt nie die der Datei. Höchstbreite 5010 px:
Luftbild 0,2 m je km-Kachel in 2 × 2 Teilblöcken, Höhen 1 m in einem Block je km. Ganzes Gebiet (8 km² Kern) in ~10 min.
Lambert-93 und UTM 31N haben denselben Mittelmeridian (3° O), die Raster sind fast deckungsgleich.
BD TOPO `hauteur` liegt im Median 2,3 m unter dem LiDAR-HD-First (Traufe), `altitude_maximale_toit −
altitude_minimale_sol` nur 0,2 m darüber (1595 Gebäude, Vaires) → `"prefer_top": true`, sonst `hauteur + 2 m`.
Overpass gestört (overpass-api.de und Spiegel 502/Zeitüberschreitung, IPv6-Route hängt): `fetch_world.py … --skip-osm`
holt nur die IGN-Daten; OSM danach mit `ROWCOACH_IPV4=1 ROWCOACH_OVERPASS=https://maps.mail.ru/osm/tools/overpass/api/interpreter`.
Bekannt: Hinter einem Stauwehr (Vichy, Pont-Barrage) liegt das Unterwasser in der Ferne auf Seehöhe (Fernwasser eben).
Gebiete: `vaires-sur-marne` (dataset:848), `lac-aiguebelette` (dataset:849), `lac-annecy` (dataset:850, Rundkurs), `lyon-saone` (dataset:851, one_way, neun Brücken), `vichy-allier` (dataset:852).

## 10. Japan (GSI, PLATEAU; JGD2011 / UTM 53/54 N)

Vorlagen `areas/toda-regatta.json` (PLATEAU LoD1/LoD2, Becken), `areas/tokyo-sumida.json` (dichte Stadt, Fluss mit
Brücken und Hochstrassen) und `areas/otsu-seta.json` (ohne PLATEAU: GSI-Gebäudeumrisse).
- Höhen: Quelle `xyz` mit `"decode": "gsi_dem_png"`: `dem5a_png` z15 (Laser 5 m; DEM1A gibt 404) für den Kern,
  `dem_png` z14 (DEM10B) für die Umgebung. Über Wasser ist DEM5A leer; prepare.py füllt aus der Umgebung, die dort 2–3 m
  über dem Spiegel liegt. Deshalb `"water_level_m"` fest setzen (Toda 1,2 m, Sumida 0,2 m, Seta 84,3 m T.P. = Biwa-See):
  dann bleiben grosse Gewässer Wasser, das Gelände darunter kommt 0,8 m unter den Spiegel, Löcher bis 300 m² werden
  geschlossen. Höhen sind T.P. (Tokyo Peil) wie bei PLATEAU.
- Luftbild: `xyz` `seamlessphoto` z18 mit `"res": 0.4` (z19 gibt 404), Umgebung z16 mit `"res": 2`. Aufnahmejahr je
  Kachel verschieden. `xyz_read` rechnet RGB direkt in uint8 um (sonst > 1 GB für grosse Umgebungen).
- Gebäude PLATEAU (`plateau.py`, `"buildings_source": "plateau"`, `"plateau": {"cities": [{name, year, url}]}`): Stadt-ZIP
  der CKAN-API (`package_show?id=plateau-<code>-<stadt>-<jahr>`, Ressource CityGML), per HTTP-Range nur
  `udx/bldg/<Masche>_bldg_6697_op.gml` der 1-km-Maschen im Gebäudegebiet. LoD2-Flächen, sonst LoD1-Volumen (nach der
  Normalen in Dach/Wand). Die Tokioter Bezirksdaten „pref“ enthalten ganze Maschen samt Nachbarbezirken → Doppelte über
  gml:id entfernen (Sumida: 97 000 → 58 000). `"lod2_max_dist_m"` (Tokio 900) nimmt in der Ferne LoD1, ausser
  Gebäuden ab 60 m (`measuredHeight`). `plateau.py … --brid` holt die Brückenmodelle `udx/brid` und nennt je Gebietsbrücke
  die Höhe der Flächen über dem Wasser; den häufigsten Wert der Deckfläche (nicht Median, nicht Pylone/Bögen) als
  `deck_m` eintragen. Toda 2022 hat nur LoD1, Itabashi 2025 LoD2.
- Gebäude ohne PLATEAU (Ōtsu): OSM ist in Japan lückenhaft (Ōtsu 2074 Umrisse, GSI 13 145). `"buildings": {"type":
  "gsi"}` liest die GSI-Vektorkacheln `experimental_bvmap` z16 (Layer `building` aus 基盤地図情報; eigener MVT-Leser
  `geofetch.mvt_decode`, kein Zusatzpaket). Höhe aus `"footprint_defaults"`: `small` 6,5 m, `large` 8 m, `kinds`
  `gsi_sturdy` (堅ろう建物) 12 m, `gsi_highrise` (高層建物) 30 m, `shed` 3,5 m; Satteldach 28° bis 200 m²
  (`pitched_max_m2`, `pitch_deg`).
- Bäume: kein offenes DSM (Tokios Punktwolke 2024 mit ungeklärter Lizenz nicht verwendet). `"chm_from": "ortho"` erzeugt
  chm.tif aus dem Luftbild: grün und rau (Kronenschatten), Höhe aus dem Abstand zum Kronenrand (3–14 m). Uferbäume und
  die Kirschbäume des Sumida-Parks kommen gut; Gebüsch und Schilf am Ufer werden teils zu kleinen Bäumen.
- Brücken ohne DSM: `deck_m` aus PLATEAU-brid (Tokio) oder geschätzt (Toda, Ōtsu); Pfeiler aus dem Luftbild 0,4 m oder
  `spans_equal`. Hochstrassen (Shuto-Expressway) als lange `beam`-Brücken mit `axis_lv95` (Mittellinie beider
  Richtungsfahrbahnen aus OSM) und `piers_s` alle 40 m, ohne Stützen weiter als 12 m im Fluss.
- Speicher (Tokio): bake.py brach bei 2,3 GB ab (Licht für 19 Mio. Texel). `"bake_bands"` gröber, `"bake_terrain_step_m": 6`,
  `"bake_keep_tall_m": 150` (sonst zerfällt der Skytree beim Vereinfachen); Vorschau mit
  `ROWCOACH_PREVIEW_TEX_REDUCE=2`.
- Overpass wie Frankreich über den Spiegel maps.mail.ru mit IPv4.
- Namensnennung: „出典：国土地理院（地理院タイル／地理院地図Vector）“ (GSI-Nutzungsbedingungen, mit CC BY 4.0 vereinbar);
  „出典：国土交通省 3D都市モデル（Project PLATEAU）<Stadt>（<Jahr>年度）“; OSM; Copernicus.
Gebiete: `toda-regatta` (dataset:853), `tokyo-sumida` (dataset:854), `otsu-seta` (dataset:855).

## 11. Polen (GUGiK, ETRS89 / UTM 33/34 N)

Das Landessystem PL-1992 (EPSG:2180) ist kein UTM-System: die Gebiete rechnen in ETRS89 / UTM 34N (EPSG:25834; Kraków,
Warszawa) bzw. 33N (EPSG:25833; Poznań, westlich von 18° O); `geofetch.py` rechnet alles aus 2180 um. Die Flagge kommt
aus `"country": "PL"` (`Course.countryCode` leitet aus 25833 sonst Deutschland ab). Vorlage `areas/krakow-wisla.json`.
- Höhen: Quelle `wcs` mit `"crs": "EPSG:2180"`, `"axes": ["x", "y"]` (x = Ost, y = Nord). NMT als float32-TIFF über
  `…/PZGIK/NMT/GRID1/WCS/DigitalTerrainModelFormatTIFF` (Coverage `DTM_PL-KRON86-NH_TIFF`, 1 m; Umgebung mit
  `SCALEFACTOR` auf 4 m, `block_m` 4000). Das NMPT gibt es offen nur als Arc/Info-ASCII-Grid 0,5 m in einer
  Multipart-Antwort (`…/PZGIK/NMPT/GRID1/WCS/DigitalSurfaceModel`, Coverage `DSM_PL-KRON86-NH`, `"format":
  "image/x-aaigrid"`, `"native_res": 0.5` → SCALEFACTOR 0,5); `geofetch._wcs_payload` packt es aus und legt float32-GeoTIFF
  ab. Gut 1–2 min und 20 MB je km-Block, ein Kerngebiet von 15–30 km² braucht 45–90 min. Beide Modelle in PL-KRON86-NH
  (die EVRF2007-Fassungen liegen 0,1–0,2 m höher; gemischt nicht verwenden). Das NMT füllt Wasser mit einer
  interpolierten Fläche; prepare.py findet die Wasserhöhe zuverlässig (Kraków 198,9 m).
- Luftbild: `wms` `…/PZGIK/ORTO/WMS/HighResolution` (Layer `Raster`, 10 cm oder besser, als 20 cm geholt; MaxWidth 4096 →
  `"max_px": 4000`). Der Dienst verlangt in WMS 1.3.0 die EPSG-Achsfolge Nord, Ost: `"axis_order": "ne"` (sonst ein falsch
  gedrehter Ausschnitt). Umgebung `StandardResolution` mit `"res": 2` (bei kleinen Massstäben liefert HighResolution nichts).
  Aufnahmejahr je Blatt verschieden; neue Bauwerke (z. B. Bahnbrücken Kraków 2021) können im NMPT fehlen, obwohl sie im
  Luftbild stehen → `deck_m` setzen.
- Gebäude: BDOT10k je Powiat (`https://opendata.geoportal.gov.pl/bdot10k/schemat2021/GPKG/<woj>/<teryt>_GPKG.zip`, ~35 MB
  Kraków), Quelle `file` mit `zip_url`, `member` `OT_BUBD_A.gpkg`, `where` `{"KATEGORIAISTNIENIA": "eksploatowany"}`.
  Keine Höhenattribute ausser `LICZBAKONDYGNACJI`; diese bewusst nicht als `levels_field`, damit die Höhe aus NMPT − NMT
  kommt (Altbauten mit hohen Geschossen). Die 3D-Gebäudemodelle (LOD1/LOD2) des GUGiK sind nicht über einen festen
  Download-Pfad je Powiat erreichbar; nicht verwendet.
- Brücken: `deck_from: dsm` passt für Strassenbrücken; Fachwerk-/Bogenbrücken (Stahlbögen über dem Deck) mit `deck_m`.
- Namensnennung: „Źródło: Główny Urząd Geodezji i Kartografii (GUGiK, geoportal.gov.pl) – Ortofotomapa, NMT/NMPT,
  BDOT10k“; die Daten des państwowy zasób geodezyjny i kartograficzny sind seit 2020 frei und kostenlos (Art. 40a Abs. 2
  Nr. 1 Prawo geodezyjne i kartograficzne); OSM; Copernicus.
- Overpass: overpass-api.de und kumi gaben 502/504, overpass.private.coffee lieferte (`ROWCOACH_OVERPASS`, IPv4).
- Umgebungs-NMT: der WCS lieferte nachts nur noch ~80 kB/s (4 MB je km in 50 s); Warszawa und Poznań deshalb ohne
  `dtm_far`, mit `"alti_far": "dgm"` (Kern-NMT, Umgebung Copernicus GLO-30 – im flachen Land unauffällig).
- Pfeiler: In Warszawa trägt OSM die Strompfeiler als `bridge:support=pier` (Umrisse, im Luftbild bestätigt); diese
  Lagen als `piers_lv95` nehmen. Die Weichsel ist frei fliessend (Wasserhöhe aus dem NMT, Warszawa 78,3 m, 0,5 m Gefälle
  über die Strecke); Buhnenfelder am Ostufer verschieben die Wassermitte → Mittellinie über ±175 m glätten.
Gebiete: `krakow-wisla` (dataset:856, one_way, 3,9 km flussab, neun Brücken), `warszawa-wisla` (dataset:857, one_way,
5,1 km flussab, acht Brücken; Kładka Abakanowicz 2024 fehlt im NMPT → `deck_m`-Profil), `poznan-malta`
(dataset:858, EPSG:25833, 2000-m-Regattabahn hin und zurück, Start an den Pontons am Ostende).

## 12. Österreich (BEV, basemap.at; ETRS89 / UTM 33N)

Das Landessystem MGI / Austria Lambert (EPSG:31287) bzw. die Gauß-Krüger-Streifen sind keine UTM-Systeme: alle
österreichischen Gebiete rechnen in ETRS89 / UTM 33N (EPSG:25833; Wien, Linz und das Salzkammergut liegen östlich
von 12° O). Die Flagge kommt aus `"country": "AT"`. Vorlage `areas/wien-alte-donau.json`.
- Höhen: Quelle `cog` mit `"scheme": "bev_als"` und `"product": "DTM"`/`"DSM"` (`geofetch.bev_als_urls`): BEV
  ALS-Höhenraster 1 m, Stichtag 15.09.2025, als COG je 50 × 50 km in EPSG:3035 (LAEA) unter
  `data.bev.gv.at/download/ALS/<DTM|DSM>/20250915/ALS_<…>_CRS3035RES50000mN<N>E<E>.tif` (E/N = Südwestecke, 5–6 GB je
  Datei, aber mit Übersichten und 512er-Blöcken: `cog_read` holt nur die nötigen Blöcke; Kern 30 km² in 1–2 min).
  `dtm_far` mit `"res": 4` aus derselben Quelle (Übersichten). Höhen in Gebrauchshöhen Adria; DGM über Wasser
  interpoliert, prepare.py findet die Wasserhöhe zuverlässig (Alte Donau 156,2 m).
- Luftbild: basemap.at `bmaporthofoto30cm` als `xyz` (`…/basemap/bmaporthofoto30cm/normal/google3857/{z}/{y}/{x}.jpeg`,
  Achtung: Zeile vor Spalte) z19 mit `"res": 0.25` (0,2 m am Boden), Umgebung z16 `"res": 2`. Der Server
  (mapsneu.wien.gv.at) liefert 2–5 Kacheln/s und setzt gelegentlich die Verbindung zurück (Wiederholung greift):
  ≈ 2–4 min je km-Kachel, Wien (30 km²) ≈ 80 min.
- Gebäude: OSM-Umrisse mit Höhe aus DSM − DTM (`buildings_footprints.py`), in Wien vollständig. Stadt Wien
  Baukörpermodell/Orthofoto 15 cm und DORIS Oberösterreich nicht verwendet (wären CC BY 4.0).
- Overpass: Die Flächennutzungsabfrage über 20 km² Wien lief auf allen Spiegeln in 504/Zeitüberschreitung →
  `"osm_split": 3` (fetch_world.py holt `landcover.json` in 3 × 3 Teilen, je 4–8 Tsd. Objekte, in Minuten).
- Namensnennung (CC BY 4.0, siehe LIZENZEN-GEODATEN.md): „Datenquelle: BEV – Bundesamt für Eich- und
  Vermessungswesen, ALS-Höhenraster DTM/DSM 1 m (Stichtag 15.09.2025), CC BY 4.0, bearbeitet; Orthofoto: basemap.at,
  CC BY 4.0, bearbeitet“; OSM; Copernicus.
- Wehre: OSM führt die Donau am Kraftwerk Ottensheim-Wilhering als eine Fläche mit Ober- und Unterwasser (11,8 m
  Unterschied). `"water_cut_lv95"` (Polygon über Wehr und Schleuse, neu in prepare.py) trennt sie; das Oberwasser
  bleibt Gelände in seiner Höhe (Luftbildtextur), sonst läge es als Grube auf dem Spiegel des Regattabeckens und
  lanes.py legte eine Schiffslinie durch das Wehr.
Gebiete: `wien-alte-donau` (dataset:859, one_way 4,3 km nordwärts von der Unteren durch den Durchlass unter der
Wagramer Straße auf die Obere Alte Donau, zwei Brücken), `linz-ottensheim` (dataset:860, 2000 m hin und zurück im
Regattabecken, Start an den Startpontons), `gmunden-traunsee` (dataset:861, Rundkurs 4,6 km gegen den Uhrzeigersinn
vor Gmunden, am Seeschloss Ort vorbei; Traunstein in der Umgebung aus dem BEV-DTM 4 m).
`hallstatt` (dataset:892, 30.11.2026): 2 × 2,68 km am Westufer des Hallstätter Sees ≈ 150 m vom Ufer, von Norden auf
Hallstatt zu (Postkartenansicht) bis vor Lahn und zurück; Wasser 507,9 m. Umgebung 28 × 30 km (Dachsteinmassiv,
Sarstein, Krippenstein) aus dem BEV-DTM 4 m, `far_step_m` 80/55 m, `far_tex` 3072/4096 px, `steep_rock` (Kalkwände) und
`tree_max_slope_deg` 58. Wahrzeichen: Türme der evangelischen Christuskirche (≈ 41 m, Höhe aus dem DSM) und der
Pfarrkirche Maria am Berg (`tower` mit Spitzhelm). basemap.at z19 lief hier mit nur ≈ 1,5–4 min je km-Kachel
(Kern 30 km² ≈ 75 min), die Umgebung z16 (≈ 5000 Kacheln) ≈ 30 min. Verkehr: Fähre (Hallstatt–Bahnhof Obertraun),
Elektroboote als `motorboot`, Plätten als `weidling`.

## 13. USA (USGS 3DEP, MassGIS; NAD83 / UTM 19N)

Alle Gebiete in NAD83 / UTM der Zone (EPSG:26901–26923; Boston EPSG:26919); die Flagge kommt aus `"country": "US"`
(Course.countryCode leitet aus 269zz nichts ab). Vorlage `areas/boston-charles.json` (eine Szene, vier Strecken).
- Höhen: Quelle `cog` mit `"scheme": "usgs_1m"` und `"product": "<3DEP-Projekt>"` (`geofetch.usgs_1m_urls`):
  USGS 1-m-DEM als COG je 10 × 10 km unter `prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/1m/Projects/<projekt>/TIFF/
  USGS_1M_<zone>_x<E/10 km>y<⌈N/10 km⌉>_<projekt>.tif` (NAVD88 m, Übersichten bis 1:32; Kern 32 km² in Minuten).
  Welche Projekte ein Gebiet abdecken, sagt die TNM-API (`tnmaccess.nationalmap.gov/api/v1/products?datasets=Digital
  Elevation Model (DEM) 1 meter&bbox=…`); Boston: `MA_CentralEastern_2021_B21` (Lidar Frühjahr 2021, laubfrei).
  `dtm_far` mit `"res": 4` aus denselben Dateien. Das DEM ist hydrogeflacht: Wasserhöhe des Charles River Basin 0,01 m.
- Oberfläche: Die USGS hat kein fertiges DSM. Neuer Quellentyp `ept` (`geofetch.ept_dsm_tiles`, braucht laspy + lazrs im
  venv): die 3DEP-Punktwolke als Entwine Point Tiles (`s3-us-west-2.amazonaws.com/usgs-lidar-public/<projekt>/ept.json`,
  EPSG:3857, Höhen wie das DEM), Knoten bis `max_depth` 10 (≈ 5 Punkte/m², Boston 3855 Knoten, 168 Mio. Punkte,
  ≈ 1,2 GB LAZ, ≈ 2 h bei einer Verbindung), höchster Punkt je 1-m-Zelle ohne Rauschklassen 7/18, Lücken bis 2 m aus der
  Nachbarschaft, Rest (Wasser) aus dem DEM. DSM − DEM auf freiem Boden ≈ 0,0–0,2 m (gleicher Höhenbezug).
- Luftbild: MassGIS-Kacheldienst `orthos2023` (ArcGIS Online, `…/MapServer/tile/{z}/{y}/{x}`, Zeile vor Spalte) als `xyz`
  z19 mit `"res": 0.25`, Umgebung z16 `"res": 2`; 15 cm, Frühjahr (laubfrei: Bäume grau-braun, Rasen fahl).
- Gebäude: OSM-Umrisse (Boston/Cambridge vollständig, 26 354) mit Höhe aus DSM − DEM. Cambridge GIS/BPDA-3D nicht
  verwendet (Lizenz nicht eindeutig).
- Overpass: maps.mail.ru zuerst (`ROWCOACH_OVERPASS`), `"osm_split": 3`.
- Brücken: Deck aus dem DSM (`deck_from: dsm`). Pfeiler der Bogenbrücken liegen im Luftbild unter dem Deck → drei Felder
  mit 40 m Mittelfeld (`spans_m`), bei schräg kreuzenden Brücken 48–52 m, sonst passen Hin- und Rückfahrt nicht durch.
  Die Grand-Junction-Bahnbrücke unter der BU Bridge hat Pfeiler (OSM bridge:support) nur 16 m quer zur Fahrt auseinander:
  neues `"route_shift": false` (bridges.py) nimmt ihre und die BU-Pfeiler aus der Streckenverschiebung; die HOCR-Linie
  ist dort von Hand mittig durch das Feld gelegt (Hindernisabstand 4 m).
- Namensnennung: „Höhen: U.S. Geological Survey, 3D Elevation Program (3DEP) – 1-m-DEM und Lidar-Punktwolke …
  (gemeinfrei/public domain), bearbeitet; Orthofoto: MassGIS (Bureau of Geographic Information), Commonwealth of
  Massachusetts, Luftbild Frühjahr 2023, bearbeitet“; OSM; Copernicus (nur Lücken).
Gebiete: `boston-charles` (dataset:865) mit `boston-hocr` (one_way 4,82 km flussauf von der BU-Bootshalle bis Christian
Herter Park, sieben Brücken), `boston-basin` (one_way 2,93 km von der Longfellow Bridge westwärts unter der Harvard
Bridge bis vor die BU Bridge), `boston-harvard` (Newell/Weld Boathouse ↔ Magazine Beach, 2 × 2,23 km, vier Brücken),
`boston-upper` (Community Rowing ↔ Eliot Bridge, 2 × 3,38 km, zwei Brücken). Stadt überall „Boston“: eine Szene,
die Streckenauswahl gruppiert nach Stadt, und der Charles ist die Grenze zwischen Boston und Cambridge.

## 14. Grossbritannien: London, Henley, Durham (EA LIDAR, synthetisches Luftbild; ETRS89 / UTM 30N)

Alle drei wie Oxford (Vorlage `areas/oxford-isis.json`): EA LIDAR Composite DTM/DSM 1 m über WCS (aus 27700 mit OSTN15),
Umgebung Copernicus GLO-30, synthetisches Luftbild aus Sentinel-2 + OSM, Gebäude aus OSM-Umrissen mit Höhe aus DSM − DTM,
Bäume aus DSM − DTM, `wall_palette` wie Oxford. EPSG:25830 (auch London bei 0,2° W liegt in Zone 30).
- Abruf: Der EA-WCS gab während des Abrufs immer wieder HTTP 429, die Wiederholungen in `geofetch.http` reichen
  (Henley 16, Durham 12, London 35 km-Blöcke je Modell; London ~25 min je Modell). Overpass war gestört (502/504 auf
  allen Spiegeln, overpass-api.de antwortet curl mit 406); maps.mail.ru mit `ROWCOACH_IPV4=1` lieferte nach mehreren
  Versuchen. Bewährt: `fetch_world.py … --skip-osm` für die EA-Daten und OSM getrennt (gleichzeitig, anderer Server).
- `henley-regatta` (dataset:862): Henley Royal Regatta Course, one_way 2118 m flussauf von der Spitze von Temple Island bis
  100 m vor der Henley Bridge (Ziel an Phyllis Court), eine Haltung zwischen Hambleden und Marsh Lock (30,6 m ODN aus dem
  DTM). Henley Bridge (fünf Steinbögen, Pfeiler gleichmässig geschätzt) hinter dem Ziel. Booms nicht modelliert.
- `durham-wear` (dataset:863): one_way ~2,6 km flussab vom Racecourse (oberhalb der Kingfisher Bridge) um die Halbinsel
  bis 75 m hinter die Prebends Bridge, ~100 m vor dem Wehr an der Old Fulling Mill. `water_cut_lv95` über dem Wehr trennt
  das Unterwasser ab (OSM führt beides als eine Fläche). Fluss 26–56 m breit, deshalb Einweg. Elvet Bridge: Pfeiler aus
  OSM `bridge:support` (Vorköpfe ober- und unterstrom gemittelt, ~12 m Raster, Öffnungen ~9,5 m); die Strecke führt durch
  den zweiten Bogen von Osten. Dafür neu in routes.py `"pier_check_back": false` und `pier_edge_min_m`/`pier_center_min_m`
  (one_way, enge Bögen). Sechs Brücken (Kingfisher, Baths, New Elvet, Elvet, Kingsgate, Prebends).
- `london-putney-chiswick` (dataset:864): Championship Course one_way 6,9 km flussauf vom Start 150 m oberhalb der Putney
  Bridge bis 110 m hinter die Chiswick Bridge (die Entscheidung nannte ~3,9 km; mit Barnes Railway Bridge und Chiswick
  Bridge sind es fast die ganzen 6,8 km des Boat Race). Tidenfluss: `"water_level_m": 1.0` (ODN, etwa mittleres Wasser
  bei Putney; Ebbe −1,5, Flut +3,5 m); das OSM-Ufer ist die Hochwasserlinie, die Szene zeigt also eher Flut. Putney Bridge
  (Pfeiler aus OSM), Hammersmith Bridge als neue Brückenart `"suspension"` in bridges.py (Türme auf den Pfeilern, Ketten
  als Parabel, Hänger alle 4 m; Mittelfeld 129,7 m), Barnes Railway Bridge (Balken mit Fachwerkmuster, Bögen über dem
  Deck nicht modelliert), Chiswick Bridge (drei Bögen, Mittelfeld 45,7 m). `"osm_split": 3` für die Flächennutzung.

- `cambridge-bumps` (dataset:897): Bumps-Strecke der Cambridge University Bumps, one_way 2,53 km flussauf vom Start
  ~90 m oberhalb von Baits Bite Lock unter der A14 hindurch, durch Grassy Corner und Ditton Corner (Fen Ditton), die
  Long Reach entlang bis ~70 m hinter die Eisenbahnbrücke von Chesterton. Cambridge liegt bei 0,12° O und damit in
  Zone 31 → **EPSG:25831** (nicht 25830 wie London/Oxford). Cam 18–35 m breit (Mitte aus dem OSM-Wasser alle 30 m
  quer zentriert), deshalb Einweg; lanes.py legt eine offene Ruderer-Linie 5,5 m rechts (eine Ausweichstelle).
  Wasser 3,5 m ODN aus dem DTM. Brücken: A14 (Deck 6,5 m fest, das DSM über der Achse ist lückenhaft), Eisenbahnbrücke
  (Deck aus dem DSM), Abbey-Chesterton Bridge (2021, noch nicht im EA-DSM → Deck 4,3 m fest). Verkehr Motorboote und
  Punts (`weidling`). Entscheidung gegen die Backs (King's College Chapel, Bridge of Sighs): dort fahren nur Punts,
  der Fluss ist 12–20 m schmal und die Bögen sind niedrig; die Ruderer fahren unterhalb von Jesus Lock. `preview_views`
  [100, 900, 1650, 2280]. standard 0,50 Mio. Dreiecke/24 MB, hoch 1,09 Mio./53 MB.
- `cambridge-backs` (dataset:900): die Backs, one_way 1,17 km flussab vom Mill Pit oberhalb der Silver Street Bridge
  unter Mathematical Bridge, King's College Bridge, Clare Bridge, Garret Hostel Bridge, Trinity Bridge, Kitchen Bridge
  und Bridge of Sighs hindurch bis ~130 m hinter die Magdalene Bridge. Eigenes Kerngebiet (die Backs liegen westlich
  des Bumps-Kerngebiets), Umgebung (Copernicus-Kachel, Sentinel-2-Mosaik) per Hardlink aus cambridge-bumps. Cam 10–24 m
  breit, Mitte aus dem OSM-Wasser alle 20 m quer zentriert, unter der Silver Street Bridge (OSM-Umriss fast
  quadratisch, Achse aus OSM way 13488289) und in der Kurve hinter Trinity Bridge von Hand gesetzt; `water_close_via_m`
  [8, 6]. Wasser 5,28 m ODN (Mill Pond und Bishop's Mill liegen höher, abseits der Strecke). Neun Bogenbrücken, Decks
  aus dem DSM bzw. fest nach DSM-Werten, wo Bäume das DSM verfälschen; Clare und Trinity Bridge mit drei Bögen (Pfeiler
  geschätzt, die Strecke führt durch den mittleren). Lichte Höhe 1,9–3,4 m wie in Amsterdam – die Kamera (2,2 m)
  streift Kitchen, Trinity und Magdalene Bridge kurz. Wahrzeichen: neuer Typ `chapel` (King's College Chapel: 92 m
  Saal mit Strebepfeilern, Seitenkapellen, zwölf Fenstern je Seite, vier Ecktürme 45 m; OSM way 164848633) und neuer
  Typ `bridge_cover` (Überdachung der Bridge of Sighs auf dem Deck aus bridges.py). Die Kapelle steht ~120 m östlich
  der Strecke hinter dem Rasen der Backs und ist beim Rudern seitlich (rechts) zu sehen, nicht voraus.
  `tree_lane_clear_m` 4 (Weiden am Ufer), `wall_palette` heller (Kalkstein, gelber Backstein). Verkehr: eine offene
  Ruderer-Linie 6 m rechts mit Ausweichstellen bis 3,5 m (`lane_rules` Ufer 0,5 m, Hindernisse 0,5 m, eigene Bahn
  3,4 m); Punts (`weidling`) bekommen keine Fahrlinie, weil die App kleine Schiffe erst ab 10 m Abstand (lanes.py ab
  20 m) zulässt. `preview_views` [68, 380, 775, 1000]. standard 0,30 Mio. Dreiecke/16 MB, hoch 0,63 Mio./32 MB.

## 15. Südamerika: Rio de Janeiro und Tigre (Copernicus, synthetisches Luftbild; SIRGAS 2000 / UTM 23S und 21S)

Beide Gebiete haben kein offenes Höhenmodell feiner als Copernicus GLO-30 und kein offenes Luftbild: Höhen aus
Copernicus GLO-30 als `"dtm": {"type": "cog", "urls": [<Copernicus-Kachel>]}` (auf 1 m interpoliert, Kern und
Umgebung `"alti_far": "dgm"`), kein Oberflächenmodell, Luftbild synthetisch aus Sentinel-2 + OSM (`synth_ortho.py`).
SIRGAS 2000 ist der amtliche Bezugsrahmen in ganz Südamerika (POSGAR 2007 in Argentinien ist eine Verdichtung davon),
deshalb auch Tigre in SIRGAS 2000 / UTM 21S (EPSG:31981); die App kennt 31977–31985. Flagge aus `"country"`.
- Copernicus misst Dächer und Kronen mit (Oberflächenmodell): in Rio liegt es im Median 13 m über den Grundhöhen der
  Gebäude, in Tigre stehen Inseln und Stadt als 5–15 m hohe Buckel. Zwei neue Optionen in prepare.py:
  `"dem_ground_points"` (Rio) breitet die Grundhöhen der Gebäudeumrisse (Feld `BASE` der IPP-Umrisse, über
  `keep_fields` in footprints.geojson) mit einem Gauss (40 m) zu einer Geländefläche aus und senkt das Höhenmodell dort
  darauf ab, gewichtet nach der Gebäudedichte (danach Median 0,1 m statt 13 m Unterschied); im Wasser und fern der
  Gebäude bleibt Copernicus. `"dem_flatten"` (Tigre, flaches Delta) öffnet das Höhenmodell grau (Radius 100 m) und
  begrenzt es auf 4,5 m.
- Bäume: kein Oberflächenmodell, und im synthetischen Luftbild ist der Wald eine glatte Textur (`chm_from: ortho`
  fand in Rio nur 9 ha Kronen). Neu `"chm_osm_wood": true` (geofetch.chm_from_ortho): OSM-Wald (natural=wood,
  landuse=forest) bekommt ein synthetisches Kronendach 7–18 m, Gebüsch 2–4 m, mit Lücken und Rauschen, aus dem trees.py
  einzelne Kronen macht (Rio: Mata Atlântica an Catacumba, Cabritos und Corcovado; Tigre: Deltainseln).
- Gebäude Rio: IPP „Edificações (2013)“ (ArcGIS-Item 124f1607b57d4292af5c0dfc2ff8572c, Instituto Pereira Passos,
  Lizenz im Item CC BY 4.0; FeatureServer `services5.arcgis.com/mgrvZxGU0bSJbVld/…/Quadras_Lotes_Edificacoes/
  FeatureServer/0`): Restitution 1 : 2000 aus Bildern 2013 mit `ALTURA`, `BASE`, `TOPO` je Umriss; Turmteile sind
  eigene Umrisse (`PROJECAO_1…6`) mit Höhe ab Grund. Übernommen `Tipo` EDIFICACAO, PROJECAO_1–6, CONSTRUCAO, GALPAO,
  CASA_DE_MAQUINA (ohne Vordächer, Ruinen, Fundamente). Das IPP-Luftbild (Mosaico 2019, „Uso público, citadas as
  fontes e mantidas as informações originais“) verbietet Veränderungen → nicht verwendet.
- Gebäude Tigre: OSM hat im Kern nur 1965 Umrisse. Neu `"supplement": {"type": "msbuildings", "urls": [...]}` in
  fetch_world.py ergänzt Microsoft Global ML Building Footprints (CDLA Permissive 2.0, Quadkey-Datei aus `dataset-links.csv`, hier
  Argentina 210321300, 169 MB) überall, wo kein OSM-Umriss liegt (+5361); ohne Höhen → `footprint_defaults` 5 / 7,5 m.
- Wasser: Rio Lagune 1,0 m (Copernicus, EGM2008); Tigre fest `"water_level_m": 0.9` (Copernicus über dem Fluss
  0,3–1,8 m). Das Meer südlich von Ipanema kommt aus den OSM-Küstenlinien (`common.osm_sea`, Abfrage
  `natural=coastline` in fetch.py) und liegt auf Lagunenhöhe.
- Namensnennung: Copernicus-DEM-Wortlaut (Art. 6 b) und Sentinel-2; Rio „Instituto Pereira Passos (IPP), Prefeitura da
  Cidade do Rio de Janeiro – Edificações (2013), CC BY 4.0, bearbeitet“; Tigre „Microsoft Global ML Building
  Footprints (CDLA Permissive 2.0)“; OSM mit openstreetmap.org/copyright.
Gebiete: `tigre-lujan` (dataset:866; hin und zurück 2 × 2650 m flussab auf dem Río Luján von der Mündung des Río
Reconquista am Paseo Victorica vorbei bis gut 400 m hinter die Mündung des Río Sarmiento, Fluss 63–140 m, Hinweg 8 m
rechts der Mitte, Mittellinie aus dem OSM-Wasser; lanes.py findet eine geschlossene Bahn mit den engen Abständen;
25 MB, 0,60 Mio. Dreiecke), `rio-lagoa` (dataset:867; Rundkurs 5355 m gegen den Uhrzeigersinn vom Ruderstadion am
Westufer, Uferabstand ≥ 57 m; Kern nach Norden bis über den Corcovado erweitert, damit der Gipfel im 1-m-Gelände liegt
– die Bauten am Gipfel kommen aus den IPP-Umrissen, die Christusstatue selbst ist nicht modelliert; der Zuckerhut liegt
in der Umgebung, ist von der Lagune aus aber hinter den Hügeln von Botafogo/Copacabana verdeckt (Sichtlinie im
Höhenmodell geprüft); 71 MB, 1,15 Mio. Dreiecke).

## 16. Norwegen: Oslo und Fjorde (Kartverket, synthetisches Luftbild; ETRS89 / UTM 32N)

Kartverket liefert alle Höhendaten landesweit in EPSG:25833; die Gebiete rechnen trotzdem in der Zone ihres Orts
(Oslo und Gudvangen: ETRS89 / UTM 32N, EPSG:25832), `geofetch.py` rechnet um. Flagge aus `"country": "NO"`. Vorlage
`areas/oslo-frognerkilen.json`.
- Höhen: Quelle `cog` mit `"scheme": "kartverket"` und `"product": "DTM1"`/`"DOM1"` (`geofetch.kartverket_urls`): COG je
  15 × 15 km (10 m Überlappung) unter `nedlasting.geonorge.no/hoydedata/<DTM1|DOM1>/33-<X>-<Y>.tif`, 0,7–1,1 GB je Datei,
  aber mit Übersichten bis 1:64 und 512er-Blöcken – Kern (15–19 km²) und Umgebung (`dtm_far` `"res": 4`, Fjord 22 × 22 km)
  in wenigen Minuten. NN2000, über dem Meer 0 m. Lizenz CC BY 4.0 („© Kartverket“, LIZENZEN-GEODATEN.md).
- Meer: OSM führt das Meer nicht als `natural=water`, sondern nur als Küstenlinie. Neu `common.osm_sea` (Küstenlinien
  zusammenfügen, mit dem um 500 m verkleinerten Umgebungsrahmen in Flächen zerlegen, je Fläche Markierungen rechts =
  Meer / links = Land der Wegrichtung zählen) und `natural=coastline` in der Abfrage von fetch.py; osm_water nimmt das Meer
  dazu (prepare.py, synth_ortho.py, routes.py, lanes.py). Für vorhandene Gebiete: Küstenlinien nachladen und an
  overpass.json anhängen. Feste Wasserhöhe `"water_level_m": 0.0`.
- Luftbild: Norge i bilder (Geovekst) ist nicht offen → synthetisch wie Grossbritannien. Sentinel-2 im Fjord: Juni hat
  Schnee bis weit herab, August tiefe Schatten an den Nordwestwänden → `"months": [7]` (Szene 11.07.2025; Schneefelder
  nur auf der Hochfläche). Oslo: 17.08.2025, einzelne Wolkenreste über dem Wasser (dort zeichnet die App ihr Wasser).
- Gebäude: OSM-Umrisse mit Höhe aus DOM1 − DTM1 (Oslo 7774, Gudvangen wenige Dutzend). FKB-Bygning ist Geovekst
  (nicht offen). Das Opernhaus wird ein flacher Block (schräges Dach nicht modelliert).
- Fjord-Gelände: die steilen Wände ergaben mit den Standardfehlern 1,7 Mio. Dreiecke im Kern. Neue Gebietsfelder in
  export.py: `"terrain_err_scale": 2.5` (erlaubter Höhenfehler je Band × 2,5) und `"far_step_m": 70` (Umgebungsgitter
  statt 100 m; dazu `"far_tex": 3072`); danach 0,65 Mio. Dreiecke Gelände. Auf fast senkrechten Wänden zieht die
  Luftbildtextur senkrechte Streifen (Projektion von oben). `"summer_grade": false` (sonst neongrüne Wiesen).
- Gebiete: `oslo-frognerkilen` (dataset:868, one_way 3,54 km vom Ausgang von Frognerkilen vor den Marinas, gegenüber
  Norske Studenters Roklub auf Bygdøy, vor Filipstad, Tjuvholmen, Aker Brygge und dem Rathaus über die Pipervika, um
  Vippetangen unter der Festung Akershus und nordwärts in die Bjørvika bis vor das Opernhaus; Frognerkilen selbst ist
  voller Stege, deshalb Start am Ausgang), `naeroyfjord-gudvangen` (dataset:869, 2 × 2,61 km hin und zurück auf der
  Fjordmitte vom Fähranleger Gudvangen nordostwärts bis vor Bakka; Fähren Gudvangen–Flåm/Kaupanger als Verkehr).
- Weitere Fjorde (27.11., Vorlage Nærøyfjord, alle EPSG:25832, Wasser 0 m, Umgebung 22 × 22 km DTM1 auf 4 m,
  Sentinel-2 Juli 2025, Stufen standard und hoch, im Bundle nur standard):
  `geirangerfjord` (dataset:872, 2 × 3,70 km von Geiranger nordwestwärts um die Biegung bei Homlung und westwärts bis
  ~2,4 km vor die Sieben Schwestern – bis zu den Wasserfällen wären es 5,6 km Einweg, die Brautschleier liegen noch
  weiter westlich), `lysefjord-preikestolen` (dataset:873, 2 × 3,09 km auf der Fjordmitte unter dem Preikestolen,
  Fjord ~1,1 km breit; Forsand liegt 10 km fjordauswärts, deshalb Start mitten im Fjord, Stadtname Forsand),
  `aurlandsfjord-flaam` (dataset:874, 2 × 2,84 km von Flåm nordnordostwärts bis etwa Kvitt) und `hjorundfjord`
  (dataset:875, 2 × 3,18 km im Norangsfjord, dem inneren Arm des Hjørundfjords, von Øye bis vor die Einmündung bei
  Urke; Kerngebiet bis über den Slogen, 1564 m). Planung der Fjordmitte vor dem Abruf aus Copernicus GLO-30 (Meer
  < 1,5 m) bzw. OSM-Küstenlinie, Kontrolle am DTM1 (Meer = 0 m).
- Steile Wände, zwei neue Gebietsfelder (nur mit dem Feld aktiv): `"steep_rock": {"slope_deg": [48, 66], "color":
  [r, g, b], "strength": 0.92}` in export.py überblendet die Luftbildtextur auf Flächen steiler als 48–66° zu einer
  Felsfarbe, deren Muster von der Höhe abhängt (waagrechte Schichtung) und deren Helligkeit nur grossräumig aus dem
  Luftbild kommt (weichgezeichnet, sonst kehren die Streifen über die Helligkeit zurück); gilt für Kern- und
  Umgebungstextur. Lysefjord mit hellerem Granitton [136, 132, 124], sonst [118, 116, 110]. `"tree_max_slope_deg": 58`
  in trees.py entfernt Bäume, wo das Gelände (5 m geglättet) steiler ist: DOM1 − DTM1 ergibt an fast senkrechten Wänden
  Scheinkronen von Dutzenden Metern, die als dunkle Säulen an der Wand hingen (7–20 % der erkannten Bäume).
  Nærøyfjord ohne die Felder (unverändert).
- `far_step_m`/`far_tex` je Stufe: standard 70 m / 3072 px, hoch 45 m / 4096 px.

## 17. Island: Þingvellir und Reykjavík (ÍslandsDEM, synthetisches Luftbild; WGS84 / UTM 27N)

ETRS89 / UTM 27N gibt es im EPSG-Register nicht (25828 ist die westlichste Zone), Islands amtliches ISN2016 rechnet in
Lambert (EPSG:8088), das die App nicht kennt → WGS84 / UTM 27N (EPSG:32627; Unterschied zu ISN2016 im Dezimeterbereich,
für eine Ruderszene ohne Belang). Flagge aus `"country": "IS"`. Vorlage `areas/thingvellir-thingvallavatn.json`.
- Höhen: ÍslandsDEM v1.0 als eine landesweite GeoTIFF-Datei 10 m (`ftp.natt.is/gisdata/raster/IslandsDEMv1.0_10x10m_
  isn2016_zmasl.tif`, 3 GB, 512er-Blöcke, zstd, ohne Übersichten) über die Quelle `cog` mit `"urls"` – `cog_read` liest
  nur die nötigen Blöcke (Kern in Sekunden, Umgebung 28 × 39 km mit `"res": 5` in wenigen Minuten). Höhen ISN2016 über
  dem Meer; Seen geglättet (Þingvallavatn 99,5 m). Ein 2-m-Modell gibt es nur als Kartendienst. Kein offenes
  Oberflächenmodell → keine Bäume aus der Vegetationshöhe, Gebäude mit `footprint_defaults`.
- Luftbild synthetisch (Sentinel-2 Juli). Neu `"synth_natural"` in synth_ortho.py: ersetzt die Klasse für `natural=…`;
  um Þingvellir ist das ganze Lavafeld (64,13–64,31° N) eine OSM-Fläche `natural=bare_rock`, in Wirklichkeit Moos und
  Birkengebüsch → `{"bare_rock": "unbekannt"}` (Sentinel-Farbe statt Asphaltgrau).
- Bäume: `chm_osm_wood` mit den wenigen OSM-Waldflächen (Birken, Fichten bei Þingvellir), ~30 Bäume.
- Stufen: alle Strecken in `standard` und `hoch` (Bundle nur `standard`, `app_qualities`). `"terrain_err_scale"` gilt
  jetzt auch je Stufe (`{"standard": 1.0, "hoch": 2.0}`, export.py): das 10-m-Modell gibt für „hoch“ keine feineren
  Einzelheiten her.
- Gebiete: `thingvellir-thingvallavatn` (dataset:870; hin und zurück 2 × 2,61 km von der Bucht vor Þingvellir (Mündung
  der Öxará, Lavaklippen) nach Süden auf den offenen See, Uferabstand ≥ 366 m; Umgebung nach Norden bis über die
  Botnssúlur und Ármannsfell, nach Süden bis zum Hengill; standard 0,24 Mio. Dreiecke/6 MB, hoch 0,48 Mio./15 MB mit
  `"far_step_m": {"hoch": 70}` – das Umgebungsgitter 28 × 39 km macht in „hoch“ (50 m) sonst 0,9 Mio. Dreiecke).
  `reykjavik-fossvogur` (dataset:871; hin und zurück 2 × 2,88 km von der Mündung des Fossvogur vor der Nauthólsvík
  nordwestwärts in den Skerjafjörður und vor der Ægisíða nach Norden, Uferabstand ≥ 140 m; Meer aus OSM-Küstenlinien,
  Wasser 0 m, Tidenhub ~4 m nicht modelliert. Der innere Fossvogur bleibt aussen vor: die Fossvogsbrú (Bus, Rad, Fuss)
  ist im Bau, Eröffnung 2028 (OSM `highway=construction`); routes.py meldete sie als drei Brückenquerungen. 7015 Gebäude
  aus OSM (1158 mit Geschossen, sonst `footprint_defaults` 6/9 m); standard 0,33 Mio. Dreiecke/15 MB, hoch 0,79 Mio./31 MB).

## 18. Kanada: St. Catharines, Vancouver, Victoria (NRCan HRDEM, synthetisches Luftbild; NAD83 / UTM 17N und 10N)

NAD83 / UTM der Zone (EPSG:269zz wie USA; NAD83(CSRS) kennt die App nicht, Unterschied ~1–2 m), Flagge aus
`"country": "CA"`. Vorlage `areas/stcatharines-martindale.json`.
- Höhen: NRCan HRDEM Mosaic 1 m (CanElevation) als Quelle `cog` mit `"urls"` auf die Mosaikkachel
  (`canelevation-dem.s3.ca-central-1.amazonaws.com/hrdem-mosaic-1m/<kachel>-mosaic-1m-dtm.tif` bzw. `-dsm.tif`; EPSG:3979,
  500 × 500 km, Übersichten bis 1:32, 512er-Blöcke – Kern und Umgebung in Minuten). Welche Kachel ein Ort braucht, sagt
  der STAC-Katalog: `datacube.services.geo.ca/stac/api/search?collections=hrdem-mosaic-1m&bbox=…` (Martindale 8_2,
  Vancouver 2_3, Victoria 1_3). Keine Daten über grossen Seen und in Alberta-Bergen (Lake Louise: nur MRDEM-30).
- Luftbild synthetisch (Sentinel-2 Juni/Juli), Gebäude OSM-Umrisse mit Höhe aus DSM − DTM, Bäume aus DSM − DTM.
- Wasser: eine Wasserhöhe je Szene. Der Martindale Pond liegt 78,4 m hoch (aufgestaut), der Ontariosee 74,3 m: der
  Ontariosee im Norden des Kerngebiets bleibt deshalb Gelände (Sentinel-Farbe), vom Boot aus hinter Häusern und Bäumen.
- Strecke aus OSM: die Regattastrecke ist als `waterway=fairway`, `sport=rowing` „St. Catharines 2K Course“ (Weg
  256790215) eingetragen, der Startsteg als `man_made=pier` – `via_lv95` folgt ihr, `"avoid": false`.
- Gebiete: `stcatharines-martindale` (dataset:876) mit `stcatharines-henley` (one_way 2,00 km nach Norden vom Startsteg am
  Südende an Henley Island vorbei bis ins Ziel vor Port Dalhousie; lanes.py findet offene Ruderer-Linien und eine
  Fahrrinne; standard 0,37 Mio. Dreiecke/17 MB, davon 0,16 Mio. Bäume; hoch 0,85 Mio./38 MB).
  `vancouver-coal-harbour` (dataset:877; hin und zurück 2 × 1,45 km von Coal Harbour östlich der Marinas südlich an
  Deadman's Island vorbei und am Stanley Park entlang bis 280 m vor Brockton Point; Meer aus OSM-Küstenlinien, Wasser 0 m,
  Tidenhub ~4 m nicht modelliert; Hochhäuser von Downtown aus DSM − DTM; die North Shore Mountains liegen ausserhalb der
  Lidar-Abdeckung und kommen aus Copernicus; standard 0,29 Mio. Dreiecke/11 MB, hoch 0,91 Mio./32 MB).
  `victoria-elk-lake` (dataset:878; Rundkurs 3,28 km gegen den Uhrzeigersinn vom Elk Lake Rowing Centre (Victoria City
  Rowing Club) am Südostufer, Uferabstand ≥ 89 m; Seespiegel 60,3 m; dichter Wald aus DSM − DTM; standard 0,41 Mio.
  Dreiecke/17 MB, hoch 1,0 Mio./41 MB). Die Regattastrecke auf dem Elk Lake (1850 m, sechs Bahnen) ist nicht in OSM
  eingetragen; deshalb die Runde.

## 19. Sightseeing-Touren und Wahrzeichen (`landmarks.py`)

Falk (27.11.2026): Strecken mit richtig coolen Sehenswürdigkeiten, beide Stufen `standard` und `hoch` (Bundle nur
`standard`). Höhenmodelle liefern Wahrzeichen nur als Klotz; deshalb baut `landmarks.py` die zentralen Wahrzeichen als
vereinfachte, klar erkennbare prozedurale Modelle (Typen, Parameter und Ablauf in BUILD.md, Abschnitt „Wahrzeichen“).
- Lage und Ausrichtung aus OSM-Umrissen (Schwerpunkt, Hauptachse des kleinsten umschliessenden Rechtecks), Masse aus
  der Literatur (Wikipedia, Betreiber); je Eintrag `source` in der Gebietsdatei und in `build/<id>/landmarks/meta.json`.
- Freistellung: Grundrisse zu ≥ 30 % in der Freistellfläche und Bäume darin fallen weg (sonst stünde der Klotz aus
  Grundriss/Oberflächenmodell bzw. eine Scheinkrone aus DSM − DTM im Modell).
- Schnelltest eines Typs ohne Gebiet: `LB()` und Typfunktion aufrufen, Arrays mit pyrender aus mehreren Richtungen
  rendern (Materialfarben statt Atlas); so sind Eiffelturm, Notre-Dame, Big Ben, London Eye, Tower Bridge, Rialto,
  Accademia und Salute entstanden.
- Neue Gebietsfelder dafür: `landmarks`, `buildings_max_route_m` (dichte Städte), `dem_fill_nearest` (AHN),
  `preview_views` (App-Vorschaubilder mit den Wahrzeichen voraus). Nahe Vorbeifahrt: Wahrzeichen stehen an Land und
  halten keine Abstände ein; auf dem Wasser genügen die vorhandenen Felder (`obstacle_dist_m`, `pier_check_back`,
  `pier_edge_min_m`/`pier_center_min_m`).

## 20. Paris: Seine vom Eiffelturm bis Notre-Dame (IGN; ETRS89 / UTM 31N)

`paris-seine` (dataset:879): one_way 5,82 km flussauf, Start im Südarm an der Île aux Cygnes (Eiffelturm voraus), unter
16 Brücken hindurch (Bir-Hakeim, Iéna, Debilly, Alma, Invalides, Alexandre III, Concorde, Senghor, Royal, Carrousel,
Arts, Pont Neuf, Saint-Michel, Petit-Pont, au Double, Archevêché), nach dem Pont des Arts südlich um die Spitze der Île
de la Cité in den Petit Bras und an der Südseite von Notre-Dame entlang. Quellen wie Lyon (Abschnitt 9). Seine 26,9 m
NGF aus LiDAR HD; Brückendecks aus dem MNS, Pfeiler gleichmässig geschätzt (OSM hat hier keine `bridge:support`).
Im Petit Bras stehen die Pfeiler eng: `pier_check_back: false`, `pier_edge_min_m` 3, `pier_center_min_m` 5.
- Wahrzeichen: Eiffelturm (OSM way 5013364, Achse 44,8°), Notre-Dame (OSM way 201611261, Fassade nach 297°), vier
  vergoldete Pylone des Pont Alexandre III. Im BD ORTHO ist Notre-Dame verpixelt; das Modell deckt die Stelle ab.
- Dichte: 25 000 BD-TOPO-Gebäude gaben in `standard` 1,4 Mio. Dreiecke; mit `buildings_max_route_m` 650,
  `trees_budget` 170 000/380 000 und `terrain_err_scale` 1,5/1,2: standard 0,78 Mio. Dreiecke/57 MB, hoch 1,61 Mio./122 MB.
- Mit `preview_views` [40, 2500, 5200, 5350]: Eiffelturm am Start, Pont Alexandre III, Notre-Dame zweimal.
- 28.11.: Kerngebiet nach Westen bis E 446,9 km erweitert. Der Start lag 117 m vom Kernrand; dort überlappt das grobe
  Umgebungsgitter (100 m, hoch 50 m) das Kerngebiet, und ein Dreieck zwischen Île aux Cygnes und Ufer lag als schräge
  Platte über dem Südarm (Mac-Test: Boot bis zum Oberkörper darin). Regel: Strecke ≥ 2 × far_step_m vom Kernrand.
  Jetzt standard 0,82 Mio. Dreiecke/59 MB, hoch 1,70 Mio./127 MB.

## 21. London: Themse von Westminster bis Tower Bridge (EA LIDAR, synthetisches Luftbild; ETRS89 / UTM 30N)

`london-westminster-tower` (dataset:883): one_way 4,56 km flussab vom Victoria Tower (Start 300 m oberhalb der
Westminster Bridge) bis 150 m hinter die Tower Bridge, 25 m links der Flussmitte (Parlament näher), vor London Bridge
weich auf die Mitte geführt, damit die Strecke mittig durch das 61-m-Klappfeld der Tower Bridge führt. Quellen und
Verfahren wie Putney–Chiswick (Abschnitt 14), feste Wasserhöhe 1,0 m ODN, `buildings_max_route_m` 750. Zehn Brücken:
Westminster (sieben grüne Bögen, Achse aus OSM-Wegen, OSM hat dort keinen Brückenumriss), Hungerford/Golden Jubilee
(Fachwerk, Pylone der Stege nicht modelliert), Waterloo, Blackfriars (rot), Blackfriars Railway (Solardach nicht
modelliert), Millennium, Southwark, Cannon Street, London Bridge (Pfeiler aus OSM `bridge:support`) und Tower Bridge
(Deck 12 m über der Szenenwasserhöhe, Pfeiler aus den OSM-Turmumrissen 21 × 57 m).
- Wahrzeichen: Elizabeth Tower (Big Ben, Zifferblätter), Victoria Tower, Central Tower, Parlamentsfront als
  `gothic_block` aus OSM relation 1567699 (Innenhöfe überdeckt, von der Themse aus nicht sichtbar), London Eye (Radebene
  aus OSM way 204068874, A-Stütze nach Osten, Fuss 3 m über Wasser), St Paul's Cathedral (Kuppel 110 m, auf 15,8 m
  Grund), Tower Bridge (Türme, Fusswege, Ketten).
- standard 0,59 Mio. Dreiecke/40 MB, hoch 1,08 Mio./75 MB; `preview_views` [30, 250, 3800, 4300].

## 22. Amazonas: Encontro das Águas, Anavilhanas, Iquitos (Copernicus, Meta/WRI-Kronenhöhe, synthetisches Luftbild; SIRGAS 2000 / UTM 21S, 20S, 18S)

Vorgaben von Falk: docs/amazonas/SPEC.md (dort auch „Umsetzung“). Neue Bausteine in `amazonas.py` (Docstring), alle nur mit
ihrem Gebietsfeld aktiv; andere Gebiete bleiben unverändert. Vorlage `areas/anavilhanas.json`.
- CRS: SIRGAS 2000 / UTM der Zone (Encontro 21S/31981 – der Zusammenfluss liegt bei −59,9° knapp östlich der Zonengrenze
  −60°; Anavilhanas 20S/31980; Iquitos 18S/31978, auch in Peru ist SIRGAS amtlich). Flagge aus `"country"` (BR, PE).
- Höhen Copernicus GLO-30 (über Wasser 11 m Manaus, 13 m Anavilhanas, 79 m Iquitos, EGM2008). Wasserstand fest
  (`water_level_m`): Encontro 11,0, Anavilhanas 13,0 (Hochwasser über `flood_lv95`), Iquitos 84,0 (≈ 5 m über dem
  Copernicus-Wasser: die Várzea vor der Stadtterrasse steht unter Wasser, Belén Bajo auf Pfählen im Wasser).
- `flood_lv95` (common.osm_water): überflutete Flächen zählen als Wasser (Anavilhanas: 230–260 m um die Strecken,
  Iquitos: die Várzea vor der Stadtkante). Copernicus misst über dem Regenwald die Kronen: `canopy_ground` (amazonas.py dem,
  nach prepare.py) legt Land nahe der Strecke auf Waldboden und lässt es dahinter weich auf die Copernicus-Fläche ansteigen,
  die als grünes Kronendach den fernen Wald darstellt (Impostor). Iquitos (Stadt): `dem_flatten` (Öffnung 80 m).
- Wald `synth_forest` (trees.py ruft amazonas.forest): Meta/WRI High Resolution Canopy Height Maps (S3
  `dataforgood-fb-data/forests/v1/alsgedi_global_v6_float/chm/<quadkey>.tif`, Quadkey Stufe 9, EPSG:3857, uint8 m, 1,2 m;
  /vsicurl liest nur den Kernausschnitt in Sekunden; CC BY 4.0, Bildquelle Maxar 2016, LIZENZEN-GEODATEN.md). Stämme als
  Poisson-Scheibe (6,5 m im Wasser, keine Gitterreihen), Höhe aus der Kronenhöhe, 2,5 % Urwaldriesen 30–44 m mit
  Schirmkrone, Unterholz mit tiefen Kronen in den Lücken, im Wasser schiefere Stämme mit dunklem Wasserrand (eigener
  Texel), überfluteter Saum bis 8 m vor dem Waldrand. Korridor nur 3 m um die Stämme; Kronen dürfen über die Bahn ragen.
  Formen: voll bis `full_m`, einfach bis `far_from_m`, dahinter die neue Form `far` (16 Dreiecke). Kein Instancing: die
  Pipeline fasst wie immer je km-Zelle ein Mesh mit einem Atlas zusammen (wenige Draw Calls), die LOD-Formen halten das
  Budget (`trees_budget`).
- Pfahlbauten `palafitas` (amazonas.py palafitas, nach buildings_footprints.py): OSM-Grundrisse 12–240 m² in der Zone bzw.
  bis 25 m vom Wasser werden aus den Gebäuden genommen und prozedural gebaut: Boden 1,5–2,5 m über dem Wasser auf Pfählen
  (unten nass und dunkel), Veranda mit Geländer, Bretterwände in bunten Farben mit Tür, Fenstern und Rahmen, Wellblech-
  Satteldach mit Rost oder Palmdach, Stege zwischen Nachbarhäusern, Kanus an der der Strecke abgewandten Seite. Licht wie
  bridges.py vorgerechnet (`bake.trace`). Bis `detail_m` volle Form und feine Textur, bis `mid_m` Eckpfähle, dahinter grob.
- Zwei Wasserfarben `water_tint`: die App zeichnet die Fläche selbst (RowingSceneController.setWaterTint,
  PhysicallyBasedMaterial mit `.transparent`-Blending, 2 cm über ihrem Wasser), weil RealityKit die Deckkraft einer
  USD-Fläche beim Import nicht übernimmt (Mac-Test 28.11.: unsichtbar). export.py legt dafür neben die Szene
  `water_tint.jpg` (Farbe), `water_tint_alpha.png` (Deckkraft) und trägt `water_tint` (Pfade, `bounds_xz`, Rauheit,
  Höhe) in course.json ein; install_courses.py/publish_catalog.py nehmen die Bilder mit. Encontro: Mischungsgrad aus der
  Helligkeit des Sentinel-2-Mosaiks im Wasser (Rio Negro dunkel, Solimões hell; 15./85. Perzentil), geglättet, mit
  Schlieren an der Grenze, Ränder ausgeblendet; die Strecke folgt der 50-%-Isolinie. Anavilhanas (Schwarzwasser) und
  Iquitos (Weisswasser) mit einer festen Farbe. Strecken ohne das Feld bleiben unverändert.
- `lane_rules` (lanes.py): eigene Abstände der Ruderer-Bahnen für das Gebiet (3 m Ufer, 2 m Hindernisse, 5 m eigene Bahn);
  überfluteter Wald (Stämme zusammengefasst) und Pfahlbauten sind Hindernisse. routes.py brauchte nichts: Strecken mit
  `via_lv95` und `"avoid": false` werden nicht umfahren.
- Gebiete: `manaus-encontro` (dataset:880), `anavilhanas` (dataset:881) mit `anavilhanas-kanal` und `anavilhanas-igapo`,
  `iquitos-belen` (dataset:882). Stufen standard und hoch, im Bundle nur standard. Zahlen im Bericht und in
  docs/amazonas/SPEC.md („Umsetzung“).
- 2. Runde (28.11.): Igapó mit Palmen, Büschen am Wasser, Stelzwurzeln, Lianen, Dickichten, Dunst-Farbverlauf und
  spiegelndem Schwarzwasser (`forest_variety`, trees.py Form PALM, `tree_extras`); Mitruderer auf der eigenen Linie
  (`traffic.follow_lane`); Iquitos 5,5 m vor den Hauskörpern mit Veranden zur Strecke. Einzelheiten SPEC „2. Runde“.

## 23. Amsterdam: Amstel und Herengracht (AHN, PDOK Luchtfoto, 3DBAG; ETRS89 / UTM 31N)

ETRS89 / UTM 31N (EPSG:25831) statt RD New (EPSG:28992, kein UTM); `geofetch` rechnet um (PROJ-Gitter
`nl_nsgi_rdtrans2018.tif` lädt `ensure_proj_grids`; neuere pyproj kennen nur `open_license=`, jetzt beide Fassungen).
- Höhen: AHN4 DTM/DSM 0,5 m über PDOK-WCS (`service.pdok.nl/rws/ahn/wcs/v1_0`, Coverages `dtm_05m`/`dsm_05m`,
  `"axes": ["x", "y"]`, `native_res` 0,5 → 1 m). Das DTM ist unter Gebäuden und über Wasser leer (40–60 % der
  Kacheln): neues Gebietsfeld `dem_fill_nearest` (prepare.py) füllt mit dem nächsten Geländewert, sonst stünden
  Copernicus-Dächer unter der Stadt.
- Luftbild: PDOK-WMS Actueel_orthoHR (0,2 m) und Actueel_ortho25 (2 m); der Dienst lehnt Bilder über ~2500 px ab
  (ServiceException) → `"max_px": 2000`.
- Gebäude: 3DBAG lod22 über WFS (`data.3dbag.nl/api/BAG3D/wfs`); BBOX und Antwort in EPSG:28992 → neues Feld
  `"native_crs"` der WFS-Quelle (geofetch.wfs_features, fetch_world.ext_footprints). Höhe `b3_h_max − b3_h_maaiveld`
  (`prefer_top`); 104 000 Teile im Kern, mit `buildings_max_route_m` 300 noch 19 400.
- Wasser: Grachtenwasser fest −0,40 m NAP. OSM trennt die Grachtenflächen an jeder Brücke und lässt an Kreuzungen
  (Reguliersgracht) bis 150 m offen: `water_close_via_m` [14, 11] schliesst Lücken entlang der Stützpunkte,
  `water_force_via_m` 8,5 erzwingt dort einen Wasserstreifen (Stützpunkte auf der Grachtenmitte). routes.py hängt die
  Teile der Rückfahrtlinie an engen Kurven jetzt aneinander (vorher Abbruch).
- `amsterdam-amstel-grachten` (dataset:884): one_way 3,16 km von der Amstel nördlich der Berlagebrug flussab unter
  Nieuwe Amstelbrug, Torontobrug und Hoge Sluis, durch die Magere Brug (Mittelöffnung 10 m, Galgen als Wahrzeichen
  `drawbridge_gallows`), links in die Herengracht und an der Goldenen Biegung entlang bis hinter die Leidsestraat.
  Grachtenbrücken als ein Bogen (Seitenbögen nicht modelliert), lichte Höhe 1,8–2,3 m aus dem AHN-DSM – die Kamera
  (2,2 m über dem Wasser) streift die niedrigsten Brücken kurz. `tree_lane_clear_m` 5 (Ulmen am Kai).
  standard 0,63 Mio. Dreiecke/41 MB, hoch 1,24 Mio./84 MB; Satteldächer der Grachtenhäuser nur dort, wo das DSM
  sie klar zeigt (378), sonst Flachdach auf Firsthöhe.

## 24. Venedig: Canal Grande (Copernicus, synthetisches Luftbild; ETRS89 / UTM 33N)

ETRS89 / UTM 33N (EPSG:25833), Flagge aus `"country": "IT"`, Stadtname „Venedig“ (en „Venice“). Kein offenes LiDAR mit
Dienst gefunden (Regione Veneto IODL 2.0 ohne WCS/Download für die Altstadt, nationales PST-LiDAR ohne Dienst für
die Lagune; LIZENZEN-GEODATEN.md) → Vorlage Tigre: Copernicus GLO-30 eingeebnet (`dem_flatten` max 2 m), Luftbild
synthetisch (Sentinel-2 Juli 2025 + OSM), Gebäude aus OSM-Umrissen mit `footprint_defaults` 11/16 m (1425 mit
Geschossen), Meer aus OSM-Küstenlinien, Wasser 0 m (Tidenhub nicht modelliert).
- Flache Lagune: die fehlerbasierte Vereinfachung des Geländes (bis 3 m Fehler in der Ferne) hob grosse Dreiecke
  zwischen Wasser (−1,8 m) und Land (+2 m) über die Wasserfläche (dunkle Platten im Bacino). Neues Gebietsfeld
  `water_floor_m` (prepare.py, nur mit fester Wasserhöhe): Füllung unter dem Wasser 3,5 m statt 0,8 m tief.
- `venezia-canal-grande` (dataset:885): one_way 3,60 km vom Ponte della Costituzione vor der Ferrovia unter Scalzi,
  Rialto und Accademia hindurch bis ins Bacino di San Marco vor der Piazzetta; Kanal 32–90 m, Mitte aus dem OSM-Wasser
  (alle 30 m quer zentriert). Wahrzeichen: Ponte degli Scalzi und Rialtobrücke (`arch_bridge`, Rialto mit Ladenzeilen
  und Portikus), Ponte dell'Accademia (`truss_arch_bridge`), Santa Maria della Salute (`domed_church` mit Voluten,
  Nebenkuppel, Glockentürmen), Campanile di San Marco, Turm der Dogana, Palazzo Ducale (`gothic_block`). Keine
  Einträge in `bridges` (die drei Brücken haben keine Strompfeiler und sind ganz Wahrzeichen).
- standard 0,70 Mio. Dreiecke/29 MB, hoch 1,03 Mio./49 MB; `preview_views` [60, 1520, 2700, 2900].

## 25. Italien: Quellen je Region, Comer See, Florenz (ETRS89 / UTM 32N bzw. 33N)

Italien hat kein landesweites offenes LiDAR mit Dienst; Höhen, Luftbilder und Gebäude liegen bei den Regionen, jede mit
eigenen Lizenzen (geprüft 30.11.2026, Belege in LIZENZEN-GEODATEN.md, Abschnitt „Italien (Comer See, Florenz)“).
CRS: ETRS89 / UTM 32N (EPSG:25832) westlich von 12° O (Lombardei, Piemont, Toskana; Lago Maggiore, Comer See, Florenz),
33N (EPSG:25833) östlich davon (Venedig, Latium: Sabaudia liegt bei 13,0° O → 25833). Die regionalen Dienste liefern in
RDN2008/UTM 32N (EPSG:6707) bzw. WGS84/UTM 32N (32632) und verstehen meist auch 25832; Unterschiede < 1 m.
Flagge aus `"country": "IT"`. Venedig siehe Abschnitt 24.

**Quellen, die für ganz Italien taugen**
- **TINITALY 1.1** (INGV, 10 m, CC BY 4.0, Zitierpflicht): WCS 2.0.1 `https://tinitaly.pi.ingv.it/TINItaly_1_1/wcs`,
  Coverage `TINItaly_1_1__tinitaly_dem`, Achsen `E`/`N`, EPSG:32632 (auch für Zone 33 – geofetch rechnet um). Ein
  Geländemodell aus Höhenlinien, Punkten und Lidar (in Städten weitgehend Geländehöhe, Uferkanten weich). Quelle `wcs` mit
  `"native_res": 10`; für die Umgebung `"block_m": 4000` (sonst 1-km-Blöcke). Gute Grundlage, wo die Region kein offenes
  DTM hat (z. B. Latium/Sabaudia, Piemont).
- Copernicus GLO-30 und Sentinel-2 wie überall. Orthofotos der **AGEA** (Agenzia per le erogazioni in agricoltura) und
  des Consorzio TeA/CGR sind in keiner Region offen – auch wenn sie im WMS einer Region erscheinen: nicht verwenden.

**Lombardei** (Geoportale della Lombardia; CSW `https://www.geoportale.regione.lombardia.it/geoportal/csw`, Esri-Geoportal:
GetRecords nur per POST mit OGC-Filter, GetRecordById mit `id=r_lombar:<UUID>`)
- DTM 5x5 (ed. 2015, CC BY 4.0, Metadaten r_lombar:FC06681A-…): ArcGIS ImageServer
  `https://www.cartografia.servizirl.it/arcgis2/rest/services/BaseMap/DTM5_RL_img/ImageServer` (F32, EPSG:32632,
  maxImageHeight 4100). Neuer Quellentyp `"type": "arcgis_image"` (`geofetch.arcgis_image_tiles`, exportImage je Kachel;
  Kern: Anfrage in 4 m, bilinear auf 1 m; Umgebung `"res": 5`). Über Seen ist der Wasserspiegel eingetragen
  (Comer See 198,0 m); prepare.py findet ihn ohne `water_level_m`. Ausserhalb der Lombardei (Schweiz, Piemont) leer →
  prepare.py füllt aus Copernicus.
- Orthofotos 2015/2018–19/2021: AGEA- bzw. TeA-Eigentum → synthetisches Luftbild. DSM: keins offen; LiDAR Bacino Lariano
  2002–03 „Copyright“. Gebäude: OSM-Umrisse mit `footprint_defaults` (DBTR nicht geprüft).
- Lago Maggiore: das Ostufer ist Lombardei (DTM 5x5), das Westufer **Piemont** (siehe unten) und der Norden Schweiz
  (swissALTI3D wäre offen). Im ImageServer ist ausserhalb der Lombardei nichts.

**Piemont** (Geoportale Piemonte; GeoNetwork-Suche `https://www.geoportale.piemonte.it/geonetwork/srv/ita/q?any=<Wort>&_content_type=json&fast=index`,
liefert Titel, Lizenz `legalConstraints` und Dienste `link`; geprüft 30.11.2026)
- DTM 5 m der Befliegung **ICE 2009–2011** (LiDAR, ganz Piemont, Eigentum der Region, CC BY 4.0, Metadaten
  r_piemon:224de2ac-023e-441c-9ae0-ea493b217a8e): WCS 2.0.1
  `https://geomap.reteunitaria.piemonte.it/ws/taims/rp-01/taimsdtmwcs/wcs_ice_2009_2011_dtm`, Coverage `DTM`,
  EPSG:32632, float32 (nodata −99). Der MapServer 6.2 versteht `subset=x(…)` nicht („extent does not intersect“), nur
  mit CRS in der Achse: `"axes": ["x,http://www.opengis.net/def/crs/EPSG/0/32632", "y,http://…/32632"]` (Quelle `wcs`,
  `"native_res": 5`, `"nodata_below": -90`; keine Codeänderung). Über dem See steht der Wasserspiegel (Lago Maggiore
  193,2 m). Das DSM 5 m (ICE, CC BY 4.0) gibt es nur als Download, ohne Dienst – nicht verwendet.
- Orthofoto RGB 2010 der Befliegung ICE (CC BY 4.0, r_piemon:ec27a3da-…): mapproxy-WMS
  `https://geomap.reteunitaria.piemonte.it/mapproxy/service`, Layer `rp_ortofoto_2010`, EPSG:32632, ~0,4 m.
  Die Aufnahme hat einen starken Blau-/Türkisstich → neues Quellenfeld `"levels"` (fetch_world.apply_levels: lineare
  Tonwertkorrektur je Kanal, 10/90-%-Perzentile über Land gegen Sentinel-2, jede Kachel einmal, Merker
  `image_core/levels.json`). AGEA 2015/2018/2021 im selben Portal: TeA/AGEA bzw. „Condizioni sconosciute“ → nicht
  verwendet; AGEA 2024 ist dort zwar mit CC BY 4.0 eingetragen, nach der Regel oben (AGEA nirgends offen) trotzdem nicht.
- Umgebung über beide Ufer (Lombardei, Piemont) einheitlich aus TINITALY (`dtm_far` mit `"same_as_dtm": false`).

**Latium** (Geoportale Regione Lazio, GeoNode `https://geoportale.regione.lazio.it/api/v2/resources?search=<Wort>`;
geprüft 30.11.2026)
- Orthofotos: AGEA 2008–2023, IT2000/CGR 1994–2005 (TeA/CGR) → nicht verwendet; Luftbild synthetisch.
- DTM 5 m (aus der CTR 2002/03, photogrammetrisch) nur als DXF je Provinz (dati.lazio.it, CC BY 4.0 bzw. ohne Angabe im
  Geoportal) – kein Dienst, nicht feiner als nötig für die flache Lagune → Gelände TINITALY 1.1.
- Lagune und Meer liegen auf Meereshöhe: prepare.py findet 0,0 m; das Kerngebiet schneidet das Meer an, der Schnitt
  am Kernrand lieferte eine GeometryCollection mit Linienresten → prepare.py behält davon nur die Flächen.

**Toskana** (Geoscopio; Katalog CSW `https://www502.regione.toscana.it/geonetwork/srv/eng/csw`, CQL `AnyText like '%…%'`)
- Ortofoto 2021, 2023, 2024/2025, 2025 RT (20 cm, Eigentum der Region, CC BY 4.0): WMS
  `https://www502.regione.toscana.it/ows_ofc/com.rt.wms.RTmap/wms` mit `"params": {"map": "owsofc_rt"}`, Layer
  `rt_ofc.5k24.32bit` (2024/2025) bzw. `rt_ofc.5k23.32bit`. `"max_px": 2000`. Der Dienst druckt links senkrecht
  „Fonte dei dati: Regione Toscana …“ ins Bild → neues Quellenfeld `"margin_m"` (wms_tiles verwirft den Rand: 10 m bei
  0,2 m, 60 m bei 2 m). Der Dienst `map=owsofc` (2016/2019/2022) ist AGEA/TeA → nicht verwenden.
- DSM 2021 1 m (Bildkorrelation, Eigentum der Region, CC BY): WMS `…/wmsraster/com.rt.wms.RTmap/wms`, `"params":
  {"map": "wmsmorfologia"}`, Layer `rt_morfologia.iddsm2021.1m.rt`, `"format": "image/tiff"` liefert float32-Höhen
  (Quelle `wms`). Über Wasser verrauscht → `water_level_m` fest setzen.
- DTM LiDAR 1 m (`rt_morfologia.iddtm.1m.irs`) gehört Italian Remote Sensing S.r.l. (nur für Behörden) → **nicht
  verwenden**; Geländemodell aus TINITALY. DTM 10 m (`iddtm.10m.rt`, aus der CTR) nicht geprüft.

**Gebiete**
- `lago-di-como` (dataset:888): out_and_back 2 × 3,70 km vom Westufer der Halbinsel von Bellagio (Gärten der Villa
  Melzi) nordwärts vor der Uferfront, um die Punta Spartivento unter der Villa Serbelloni und über den See bis ~150 m vor
  Varenna. Kern 4 × 5,3 km, Umgebung 31 × 31 km (Grigna 2410 m, Legnone) aus dem DTM 5x5 (5 m), `far_step_m`/`far_tex`
  wie die Fjorde. Synthetisches Luftbild mit neuem Gebietsfeld `"roof_palette"` (synth_ortho.py: Ziegeldächer in
  Terrakotta statt der Schiefer-/Blechtöne), Bäume aus dem Luftbild + OSM-Wald (`chm_from: ortho`, `chm_osm_wood`).
  Sentinel-2: das Gebiet liegt auf T32TNR und T32TNS; s2_far nahm nur Szenen einer Kachel (29 % Lücke) → neue Felder in
  `ortho_far`: `"greedy": true` (je Schritt die Szene, die die meisten offenen Pixel füllt, beide Kacheln abwechselnd
  bewertet), `"max_scenes"`, `"n_rate"`, `"max_cloud"`; ohne die Felder unverändert. Szenen 09.06.2025.
  Fähren, Kursschiffe, Motor- und Segelboote. standard 0,53 Mio. Dreiecke/14 MB, hoch 1,28 Mio./33 MB.
- `lago-maggiore` (dataset:899): out_and_back 2 × 2,20 km von ~200 m vor der Uferpromenade von Stresa nordwestwärts
  ~130 m östlich an der Isola Bella vorbei, zwischen Isola Bella und Isola dei Pescatori hindurch, Wende ~200 m vor
  der Isola dei Pescatori (Uferabstand ≥ 70 m). Kern 4,5 × 5 km (DTM 5 m Piemont, Orthofoto 2010 mit `levels`),
  Umgebung 30 × 30 km mit Mottarone (TINITALY). Wahrzeichen (landmarks.py, neuer Typ `terrace_garden`): der barocke
  Terrassengarten der Isola Bella (zehn Stufen bis 22 m über dem See; Kanten auf den Höhenlinien des DTM, Feld
  `level_rects`, weil das glatte DTM die Terrassen als Hügel enthält und einfache Stufen sonst darin versinken),
  Teatro Massimo mit dem Einhorn der Borromeo. Palazzo Borromeo als OSM-Grundriss mit 20 m über das neue Gebietsfeld
  `footprint_heights` (buildings_footprints.py: {"way/…": Höhe}). Fähren, Kursschiffe, Motor- und Segelboote.
  standard 0,62 Mio. Dreiecke/22 MB, hoch 1,64 Mio./58 MB.
- `sabaudia` (dataset:901): Lago di Paola, die Küstenlagune der italienischen Rudernationalmannschaft; out_and_back
  2 × 2,66 km vom Südende der Stadtbucht von Sabaudia (~450 m südöstlich der Brücke) südsüdostwärts in der Mitte der
  langen Geraden (Lagune ~230 m breit, Uferabstand ≥ 62 m) bis vor das Südbecken, Monte Circeo (541 m) voraus.
  ETRS89/UTM 33N, Gelände TINITALY (Lagune und Meer 0,0 m), Luftbild synthetisch (Sentinel-2 + OSM, `roof_palette`,
  `summer_grade` aus: Mittelmeer). Die Macchia auf dem Dünenstreifen zwischen Lagune und Meer fehlt in OSM → neues
  Gebietsfeld `extra_wood_lv95` ([{"kind": "scrub"|"wood", "ring": […]}], geofetch._osm_wood: wie OSM-Wald für
  `chm_osm_wood`). Kerngebiet 2,9 × 4,2 km (synth_ortho braucht je km² einige Minuten), Umgebung 28 × 30 km.
  Bojenbahnen und die Brücke Ponte Giovanni XXIII (hinter dem Start) nicht modelliert. Verkehr nur Trainerboote
  (`motorboot`, Dichte 0,3). standard 0,58 Mio. Dreiecke/17 MB, hoch 0,99 Mio./34 MB (`terrain_err_scale` hoch 1,8).

## 26. Slowenien: Bleder See (ARSO-Lidar, GURS-Orthofoto; ETRS89 / UTM 33N)

ETRS89 / UTM 33N (EPSG:25833), Flagge aus `"country": "SI"`. Das Landessystem D96/TM (EPSG:3794) hat denselben
Mittelmeridian 15° O; `geofetch.py` rechnet um. Vorlage `areas/bled.json`.
- Höhen: neue Quelle `"type": "arso_lidar"` (`geofetch.arso_lidar_tiles`): Lidar-Befliegung 2014/15 der Agencija RS za
  okolje (ARSO, Ministrstvo za okolje in prostor) als 1-km-Blätter in D96/TM unter
  `gis.arso.gov.si/lidar/<dmr1|gkot/laz>/b_NN/D96TM/…` (`TM1_<E>_<N>.asc` Geländemodell DMR1 1 m als Text x;y;z,
  27 MB; `TM_<E>_<N>.laz` klassierte Punktwolke GKOT, 5–6 Punkte/m², 20–30 MB). Der Lieferblock `b_NN` steht nur im Pfad;
  die Funktion sucht ihn mit HEAD-Anfragen (`"blocks": ["b_36"]` als Hinweis, Cache `arso_cache/blocks.json`).
  `"product": "dmr1"` → `dgm/`, `"product": "dsm"` → `bdom/` (höchster Punkt je 1-m-Zelle ohne Klassen 7/18,
  Lücken aus DMR1). Höhen in Gebrauchshöhen (Bleder See 475,9 m). Server schnell (30 MB/s), Kern 24 km² + Umgebung
  13 × 14,5 km auf 4 m (`dtm_far` mit dem neuen Feld `"bounds_lv95"`, Rest Copernicus GLO-30) in ~25 min.
  Die neue zyklische Befliegung CLSS 2023–2025 (GURS, clss.si) gibt es nur über einen Betrachter mit 20 Downloads/Tag
  – nicht verwendet.
- Lizenz Lidar: ARSO nennt auf der Seite keine Lizenzformel; ARSO hat OpenDEM schriftlich bestätigt: „free of charge
  to use, modify and re-use. Please refer to source: Ministry of the environment and spatial planning, Slovenian
  environment agency“ (opendem.info/opendemeu_meta_slovenia.html). Das erlaubt Weitergabe bearbeiteter Werke mit
  Quellenangabe (wie CC BY); Namensnennung „Lidarski podatki 2014/15, ARSO, MOP“. Falls ARSO das anders sieht:
  Ersatz Copernicus GLO-30 (dann ohne Burgfelsen in 1 m).
- Luftbild: GURS DOF025 (25 cm) über WMS `https://ipi.eprostor.gov.si/wms-si-gurs-dts/wms`,
  Layer `SI.GURS.ZPDZ:DOF025`, `"crs": "EPSG:3794"`, `"max_px": 4000` (0,25 m je km-Kachel = 4 Anfragen, ~1 min);
  Umgebung `SI.GURS.ZPDZ:DOF050` auf 2 m. GURS-Daten stehen unter CC BY 4.0 (e-prostor.gov.si „Access to geodetic
  data“, INSPIRE-Metadaten Ortofoto); Namensnennung „Geodetska uprava Republike Slovenije, DOF025/DOF050“.
  ipi.eprostor.gov.si/jgp und eprostor.gov.si/imps antworten von der Spark nicht (403/Verbindungsabbruch).
- Gebäude: OSM-Umrisse mit Höhe aus DSM − DMR (2768 im Kern). Kataster-Gebäude (GURS KN/KS) nicht verwendet.
- `water_cut_lv95` schneidet ein Schwimmbecken am Südufer aus (lag zufällig auf Seehöhe; prepare.py hob sonst das Land
  darum bis 16 m an).
- `bled` (dataset:889): Rundkurs 3,85 km im Uhrzeigersinn: Start im Westteil vor Mala Zaka, Nordufer ostwärts unter
  der Burg, vor dem Ort herum, Südufer westwärts, westlich an der Insel vorbei. Wahrzeichen: Glockenturm der Marienkirche
  (`tower`, 54 m, Spitzhelm); Kirche und Burg aus Grundriss + DSM. `steep_rock` (Burgfelsen, Wände der Julischen Alpen),
  `tree_max_slope_deg` 58. Verkehr: Pletna-Boote als `weidling`, Tretboote (Motorboote sind auf dem See verboten).
- `firenze-arno` (dataset:891): out_and_back 2 × 1,61 km zwischen den Wehren (Start ~110 m unterhalb der Pescaia di San
  Niccolò, Wende ~95 m vor der Pescaia di Santa Rosa – länger geht es zwischen den Wehren nicht), Hinweg 6 m rechts der
  Flussmitte (Mitte aus dem OSM-Wasser alle 35 m quer zentriert), Rückfahrt 12 m links. Geländemodell TINITALY (10 m;
  die Kaimauern werden zu steilen Böschungen), Gebäude OSM-Umrisse mit Höhe aus DSM 2021 − TINITALY
  (`buildings_max_route_m` 700), Bäume aus DSM − TINITALY, Orthofoto 2024/2025. Wasser fest 42,0 m (`water_level_m`,
  Median des DSM zwischen den Wehren; das DSM ist über Wasser verrauscht); Ober- (≈ 45,5 m) und Unterwasser (≈ 36,6 m)
  sind nicht getrennt und liegen in der Szene auf derselben Höhe, die Wehre selbst sind nicht modelliert.
  Brücken (bridges.py, Deck aus dem DSM): Ponte alle Grazie und Ponte alla Carraia (je fünf Bögen) und Ponte Santa
  Trinita (drei Bögen); OSM hat keine Pfeiler, deshalb `piers_s` mit einem 32-m-Mittelfeld genau um die Bahn (Hin- und
  Rückfahrt ≥ 6 m vom Pfeiler) und `route_shift: false` – sonst schob routes.py die Bahn hin und her, weil bei
  gleichmässig geschätzten Feldern (~23 m frei) Hin- und Rückfahrt (12 m auseinander) nie beide 6 m Abstand halten.
  Santa Trinita passt zum Luftbild, bei Carraia und Grazie liegen die echten Pfeiler etwas anders.
  Wahrzeichen (landmarks.py): neuer Typ `shop_bridge` für den **Ponte Vecchio** (drei Segmentbögen 27/30/27 m mit
  Vorköpfen, bunte Ladenhäuser mit Erkern auf Holzkonsolen, Vasari-Korridor auf der Ostseite, offene Mitte mit Loggia;
  Gehweg und Dachhöhen aus dem DSM; OSM hat dort nur den Fussweg, kein Brückenumriss), dazu der Turm des Palazzo
  Vecchio (`tower`, 94 m, Lage aus dem DSM-Maximum) und die Domkuppel (`domed_church`, Langhaus als OSM-Grundriss mit
  height 25). Die Kuppel ist vom Fluss aus hinter den Häusern kaum zu sehen, der Turm ragt über die Uffizien.
  lanes.py findet mit den üblichen und engen Abständen keine geschlossenen Ruderer-Bahnen (Wende zu eng) und legt wie in
  Oxford offene Linien (−9 m, +21 m Gegenrichtung). Verkehr nur Motorboote. `preview_views` [60, 450, 950, 2080].
  standard 0,27 Mio. Dreiecke/22 MB, hoch 0,49 Mio./51 MB.

## 27. Neuseeland: Lake Wakatipu, Lake Karāpiro (LINZ auf AWS Open Data; WGS84 / UTM 59S und 60S)

NZGD2000 / NZTM (EPSG:2193) ist kein UTM-System und der App unbekannt → WGS84 / UTM der Zone (Queenstown 168,7° O →
59S, EPSG:32759; Karāpiro 175,5° O → 60S, EPSG:32760; Unterschied NZGD2000–WGS84 < 1 m). Flagge aus `"country": "NZ"`.
Vorlage `areas/queenstown-wakatipu.json`. Lizenzprüfung LIZENZEN-GEODATEN.md, Abschnitt „Neuseeland“.
- Toitū Te Whenua LINZ legt Höhen und Luftbilder als COGs (NZTM 2193) mit STAC-Katalog offen auf AWS ab (Buckets
  `nz-elevation`, `nz-imagery`, Region ap-southeast-2, ohne Anmeldung; der LINZ Data Service braucht dagegen einen
  API-Schlüssel). Neues Kachelschema `"scheme": "linz"` (`geofetch.linz_urls`): Dateinamen nach dem NZTopo50-Blattschnitt
  (24 × 36 km; Spalte = (E − 988 000) // 24 000, Reihen AS, AT, … ohne I/O, Oberkante BD bei N 5 838 000), `"product":
  "<bucket>/<collection>[@5000]"`.
- Höhen: landesweite Mosaike `new-zealand/new-zealand/dem_1m` und `dsm_1m` (je Blatt eine COG, 2008–2026 beflogen,
  NZVD2016) über `cog` + `scheme`; Umgebung `dtm_far` `"res": 5` (Übersichten der COGs; 34 × 32 km in wenigen Minuten).
  Fehlende Blätter (Meer, z. B. CB10) geben 404 und bleiben Copernicus. Lake Wakatipu im DEM 308,9 m (prepare.py findet
  ihn aus den Referenzpunkten).
- Luftbild: Befliegungen der Städte/Regionen (`<region>/<befliegung>_<auflösung>m/rgb/2193/<blatt>_5000_<RRCC>.tiff`,
  1:5000-Kacheln 2,4 × 3,6 km). Der Quellentyp `"ortho": {"type": "cog", "scheme": "linz", "product": …,
  "fallback_product": …, "res": 0.25}` bestimmt die Kacheln je km-Kachel (fetch_world.py) und überspringt fehlende; Lücken
  füllt die zweite Befliegung. Die Stadtbefliegungen enden kurz hinter dem Ufer – über dem See bleibt das Luftbild
  schwarz, dort zeichnet die App ihr Wasser. Welche Befliegungen es gibt: `https://nz-imagery.s3.ap-southeast-2.amazonaws.com/?list-type=2&delimiter=/&prefix=<region>/`,
  Ausdehnung, Lizenzgeber und Datum in `<…>/rgb/2193/collection.json`. **Lizenzgeber je Befliegung beachten** (Queenstown:
  Queenstown Lakes District Council, Otago: Otago Regional Council, Waipā/Waikato: CoLAB); alle CC BY 4.0.
- Gebäude: OSM-Umrisse (die neuseeländischen OSM-Gebäude sind grösstenteils aus den LINZ NZ Building Outlines, CC BY 4.0,
  importiert) mit Höhe aus DSM − DEM; die LINZ Building Outlines selbst (LDS, API-Schlüssel) nicht verwendet.
- Bäume aus DSM − DEM, Umgebungsfarben Sentinel-2 aus dem Südsommer (`"months": [1, 2, 12, 3]`).
- `queenstown-wakatipu` (dataset:893): out_and_back 2 × 2,92 km von der Queenstown Bay vor der Uferpromenade
  südwestwärts westlich an der Landzunge der Queenstown Gardens vorbei aus der Bucht und südwärts auf den offenen See
  (Cecil Peak voraus, links Kelvin-Halbinsel und Remarkables, rechts Walter Peak), Uferabstand ≥ 84 m. Kern 3,9 × 5,5 km,
  Umgebung 34 × 32 km bis über die Remarkables (2319 m) und Walter Peak; `far_step_m`/`far_tex` wie die Fjorde,
  `steep_rock`, `tree_max_slope_deg` 58, `terrain_err_scale` hoch 2,2, `trees_budget` hoch 300 000. Verkehr: TSS Earnslaw
  als `raddampfer` (der echte Dampfer hat Schrauben, keine Radkästen; näher kommt kein vorhandener Typ), Kursschiffe,
  Motorboote. standard 0,77 Mio. Dreiecke/23 MB, hoch 1,55 Mio./48 MB.
- `karapiro` (dataset:895): Regattastrecke 2000 m (Weltmeisterschaften 1978 und 2010), out_and_back gerade nach
  Nordwesten (319°) vom Start im Südosten bis ins Ziel ~150 m östlich des Sir Don Rowlands Centre vor der Mighty River
  Domain, kurz vor der Staumauer. Die Bojenbahnen stehen nicht in OSM; die Linie ist die 2000-m-Gerade mit dem grössten
  Uferabstand (≥ 141 m) im OSM-Wasser. Bojenbahnen nicht modelliert (wie Rotsee, Grünau). Wasser 52,0 m (LINZ-DEM).
  Luftbild Waipā 2026 0,1 m (Lücken Waikato 2021), Lizenzgeber CoLAB. Kern 3,1 × 3,3 km, Umgebung 20 × 22 km mit dem
  Maungatautari. Nur Motorboote als Verkehr. standard 0,37 Mio. Dreiecke/13 MB, hoch 1,04 Mio./39 MB.

## 28. Australien: Sydney Harbour (Geoscience Australia, synthetisches Luftbild; WGS84 / UTM 56S)

GDA2020 / MGA Zone 56 (EPSG:7856) ist ein UTM-artiges System, aber der App unbekannt → WGS84 / UTM 56S (EPSG:32756;
GDA2020 und WGS84 liegen < 1 m auseinander). Flagge aus `"country": "AU"`. Vorlage `areas/sydney-harbour.json`.
Lizenzprüfung LIZENZEN-GEODATEN.md, Abschnitt „Australien“.
- Höhen: Geoscience Australia, „Digital Elevation Model (DEM) of Australia derived from LiDAR 5 Metre Grid“ (236
  Befliegungen 2001–2015, Küstenzone und Städte, AHD), CC BY 4.0. Der ArcGIS-WCS
  `services.ga.gov.au/gis/services/DEM_LiDAR_5m_2025/MapServer/WCSServer` liefert in GDA94 geographisch (EPSG:4283) und
  lehnt WCS-2.0.1-`subset` mit HTTP 400 ab; neuer Quellentyp `"type": "wcs10"` (`geofetch.wcs10_tiles`: WCS 1.0.0 mit
  BBOX/RESX/RESY in Grad, Coverage `1`). Kern in 4 m angefragt und bilinear auf 1 m, Umgebung 5 m. Der Server blockt
  zeitweise mit CloudFront-403. Über dem Hafen liegt das DEM bei 0,6–1,6 m (interpoliert) → `"water_level_m": 0.0`, Meer
  aus OSM-Küstenlinien, Gezeiten (~1–2 m) nicht modelliert.
- Nicht verwendet: das NSW-LiDAR 1 m (DEM/Punktwolke, CC BY 4.0, nur über das ELVIS-Bestellportal
  elevation.fsdf.org.au; dessen Anwendung lädt von der Spark nicht, keine direkten Kachel-URLs) und das 5-m-DEM aus
  Stereobildern der NSW Spatial Services (`maps.six.nsw.gov.au/…/NSW_5M_Elevation/ImageServer`, Lizenzangaben
  uneinheitlich). **NSW Imagery** (SIX Maps): das Infoblatt nennt „Creative Commons Australia Attribution 4.0“, verlinkt
  aber CC BY-ND 4.0, die Katalogeinträge nennen CC BY 3.0 oder keine Lizenz → nicht offen genug, Luftbild synthetisch
  (Sentinel-2 Januar 2025 + OSM).
- Gebäude: 5113 Gebäude aus 7233 OSM-Umrissen im Kern (3,8 × 4,2 km bis in die CBD), Höhe bei gut der Hälfte aus
  `building:levels`/`height`, sonst `footprint_defaults` 7/12 m; ohne Oberflächenmodell keine Dachformen aus Messdaten. Bäume aus dem synthetischen
  Luftbild (`chm_from: ortho`) und OSM-Wald (`chm_osm_wood`, Royal Botanic Garden).
- Wahrzeichen (landmarks.py, zwei neue Typen): `steel_arch_bridge` für die **Harbour Bridge** (zwei Bogenfachwerke
  503 m Spannweite, Obergurt bis 134 m, Untergurt bis 116 m, Pfosten/Diagonalen in 28 Feldern, Querverbände, Fahrbahn
  49 m lichte Höhe an Hängern bzw. auf Stützen, je Ufer zwei Granitpylone 89 m mit Portalsturz, fünf Vorlandfelder als
  Fachwerkträger; Lage und Achse 26,7° aus den OSM-Pylonumrissen) und `opera_shells` für das **Opernhaus** (Granitsockel
  mit Treppe zur Stadt, drei Schalengruppen: Konzertsaal, Joan Sutherland Theatre, Restaurant; je Schale zwei gewölbte
  Hälften mit Grat und Glaswand an der offenen Stirn; Lage aus OSM relation 9596872, Achse 12°). Die Brücke ist ganz
  Wahrzeichen (kein Eintrag in `bridges`).
- `sydney-harbour` (dataset:894): out_and_back 2 × 2,19 km von Goat Island ostwärts zwischen Balmain/Blues Point und
  Barangaroo, mittig unter dem Hauptbogen der Harbour Bridge (nach ~1,1 km), vor Circular Quay und östlich an Bennelong
  Point vorbei in die Farm Cove (Wende vor dem Botanischen Garten), Uferabstand ≥ 72 m. Verkehr Kursschiffe (Fähren),
  Segel- und Motorboote. `preview_views` [30, 700, 1250, 3000]. standard 0,43 Mio. Dreiecke/21 MB, hoch 0,94 Mio./44 MB.

## 29. Tschechien: Moldau in Prag (ČÚZK DMR 5G/DMP 1G, Ortofoto ČR; ETRS89 / UTM 33N)

ETRS89 / UTM 33N (EPSG:25833), Flagge aus `"country": "CZ"`, Stadt „Prag“ (en „Prague“). Vorlage `areas/praha-vltava.json`.
Seit 1. 7. 2023 sind ZABAGED® (mit dem výškopis DMR 5G/DMP 1G) und das Orthofoto offene Daten unter CC BY 4.0
(Quellenangabe „ČÚZK, [Jahr]“, bei Bearbeitung Beschreibung der Bearbeitung; LIZENZEN-GEODATEN.md, Abschnitt „Tschechien“).
- Höhen: ArcGIS ImageServer `https://ags.cuzk.gov.cz/arcgis2/rest/services/dmr5g/ImageServer` (DMR 5G) und `…/dmp1g`
  (DMP 1G), beide aus der Lidar-Befliegung 2009–2013 als TIN; vorhandener Quellentyp `arcgis_image` mit `"crs":
  "EPSG:25833"` – der Server (S-JTSK/Křovák East North, 5514) projiziert selbst um, `"native_res": 1`; Kern in 1 m,
  Umgebung (`dtm_far`) in 5 m. Höhen in Bpv (Balt), Moldau oberhalb des Šítkovský-Wehrs 187,9 m. Weitere Dienste:
  `dmr4g` (5-m-Raster), `dmp` (DMP OK aus Bildkorrelation 0,5 m, nicht verwendet).
- Luftbild: WMS `https://ags.cuzk.gov.cz/arcgis1/services/ORTOFOTO/MapServer/WMSServer`, Layer `0`, `"crs": "EPSG:32633"`
  (25833 bietet der Dienst nicht an; Unterschied < 1 m), `"max_px": 4000`; Kern 0,25 m, Umgebung 2 m. Kein Wasserzeichen.
- Gebäude: OSM-Umrisse mit Höhe aus Geschossen bzw. DMP 1G − DMR 5G (9775 im Kern). ZABAGED-Gebäude und das 3D-Modell
  von IPR Praha nicht verwendet.
- Overpass war überlastet (overpass-api.de 502/504, kumi.systems Zeitüberschreitung); `ROWCOACH_OVERPASS` mit
  maps.mail.ru und `ROWCOACH_IPV4=1` lieferte.
- `praha-vltava` (dataset:896): out_and_back 2 × 2,25 km in der Haltung oberhalb des Šítkovský-Wehrs, wo die Prager
  Rudervereine trainieren (ČVK, Blesk, Slavia): Start vor dem Veslařský ostrov in Podolí, flussab am Vyšehrad vorbei,
  unter der Eisenbahnbrücke und dem Palackého most hindurch bis ~125 m vor den Jiráskův most; die Prager Burg mit dem
  Veitsdom liegt die ganze Zeit voraus. Die Haltung zwischen Šítkovský- und Staroměstský-Wehr (Karlsbrücke) ist nur
  ~0,9 km lang – deshalb nicht befahren, aber Jiráskův most, Most Legií und Karlsbrücke stehen in der Szene (alle
  Wasserflächen auf 187,9 m; die Wehre sind nicht modelliert, das Unterwasser liegt real ~2 m tiefer). Hinweg ~25 m
  östlich der Flussmitte, am Palackého most schiebt routes.py die Bahn um 16 m in die Bogenmitte.
  Brücken (bridges.py): Eisenbahnbrücke (Fahrbahn 10 m, Pfeiler aus OSM `bridge:support`), Palackého most (Pfeiler aus
  dem Orthofoto), Jiráskův most, Most Legií, Karlův most (Felder gleichmässig geschätzt, Decks aus dem DMP 1G).
  Wahrzeichen (landmarks.py): Veitsdom als `cathedral` mit dem neuen Feld `tower_spire_m` (Spitzhelme der Westtürme,
  82 m; Achse aus OSM, Türme aus dem DMP-Maximum) und Hauptturm (`tower`, grüne Haube, ~96 m), Doppeltürme der Basilika
  St. Peter und Paul auf dem Vyšehrad (`tower`, 58 m), neuer Typ `through_truss` für die Fachwerkträger der
  Eisenbahnbrücke (gekrümmter Obergurt 16–20,7 m über dem Wasser aus dem DMP 1G). Verkehr Ausflugsschiffe und
  Motorboote; lanes.py: Ruderer-Bahnen −28/+40 m. `preview_views` [100, 800, 1600, 2150].
  standard 0,73 Mio. Dreiecke/45 MB, hoch 1,45 Mio./87 MB.

## 30. Ungarn: Donau in Budapest (Copernicus, synthetisches Luftbild; ETRS89 / UTM 34N)

ETRS89 / UTM 34N (EPSG:25834; 19° O), Flagge aus `"country": "HU"`. Vorlage Venedig (Abschnitt 24): kein offenes
Lidar und kein offenes aktuelles Luftbild (Lechner Tudásközpont: Orthofotos erst nach zehn Jahren frei, ohne Dienst;
LIZENZEN-GEODATEN.md, Abschnitt „Ungarn“) → Copernicus GLO-30, Sentinel-2 + OSM (synthetisches Luftbild), OSM-Umrisse.
- Copernicus misst in der Stadt ganze Häuserblöcke mit. `dem_flatten` mit Öffnung 70 m (ohne `max_m`: das ist eine
  absolute Obergrenze und drückte beim ersten Versuch das ganze Gebiet auf 12 m) und dem neuen Feld `caps`
  (prepare.py): Obergrenze 107 m nur östlich einer Linie durch den Budaer Arm und die Flussmitte (Pest, Margareteninsel);
  der Burgberg (150–169 m) und der Gellértberg bleiben. Achtung: prepare.py baut dem_core.tif/dem_far.tif nur neu, wenn
  man sie vorher löscht. Wasser 98,0 m.
- `budapest-duna` (dataset:898): out_and_back 2 × 3,37 km flussab vom Pester Arm neben der Margareteninsel durch das
  mittlere Pester Feld der Margit híd, ~40 m östlich der Flussmitte am Parlament vorbei, unter dem Mittelfeld der
  Kettenbrücke hindurch bis ~600 m vor die Erzsébet híd. Brücken (bridges.py, Decks 11 m fest, kein DSM): Margit híd
  (Achse mit Knick an der Insel, Pfeiler aus OSM `bridge:support`), Széchenyi lánchíd (`suspension`, Pylone aus OSM,
  Mittelfeld 202 m), Erzsébet híd (`suspension` mit `towers_s` an den Ufern, weiss).
  Wahrzeichen (landmarks.py): neuer Typ `parliament` (Országház: Flügel mit roten Satteldächern, Risalite und Fialen zur
  Donau, 16-eckiger Tambour mit Fialenkranz, Rippenkuppel bis 96 m), neuer Typ `gate_pylon` (Steinpylone der
  Kettenbrücke als Triumphbogen, 48 m; Deck, Ketten und Hänger aus bridges.py), Burgpalast und St.-Stephans-Basilika
  (`domed_church`), Glockenturm der Matthiaskirche (`tower`, 78 m). Ohne Oberflächenmodell stehen alle mit festem
  `base_m` (Grundhöhe aus dem eingeebneten Copernicus). Verkehr Ausflugsschiffe und Motorboote; Ruderer-Bahnen −9/+22 m.
  `preview_views` [150, 1700, 2600, 3250]. standard 0,45 Mio. Dreiecke/33 MB, hoch 0,82 Mio./61 MB.

## 31. Schottland: Loch Ness mit Urquhart Castle (Copernicus, synthetisches Luftbild; ETRS89 / UTM 30N)

ETRS89 / UTM 30N (EPSG:25830, wie die übrigen britischen Gebiete), Flagge aus `"country": "GB"`, Stadt „Drumnadrochit“.
- LiDAR: Das Scottish Remote Sensing Portal legt die Scottish Public Sector LiDAR Phasen 1–6, das National LiDAR
  Programme, HES- und Küstenbefliegungen offen auf AWS ab (`s3://srsp-open-data/lidar/…/dtm/27700/gridded/`, OGL v3;
  Phase-2-LAZ nur nicht kommerziell). Geprüft 30.11.2026 mit der Bucket-Liste: um Loch Ness gibt es nur NH43/NH53
  (Phase 1, Inverness, bis N 834 000); Urquhart und das Loch (NH52) sind in keiner Phase, im National LiDAR Programme
  (bisher NG–NY ohne NH), HES oder den Küstenbefliegungen. Das Scottish Land LiDAR Programme 2025–2027 ist noch nicht
  frei abrufbar → Copernicus GLO-30 für Kern und Umgebung (`"alti_far": "dgm"`), auf 1 m interpoliert; Loch Ness 16,0 m.
  OS Terrain 50 (OGL) wäre gröber (50 m) – nicht verwendet.
- Luftbild synthetisch (Sentinel-2 14.05.2025 + OSM) wie die übrigen britischen Gebiete; Bäume aus dem Luftbild und
  OSM-Wald (`chm_osm_wood`), `tree_mix` alpine (Nadel- und Laubwald an den Hängen).
- `loch-ness` (dataset:902): out_and_back 2 × 2,77 km von der Mitte der Urquhart Bay südwärts, ~190 m östlich am Grant
  Tower vorbei, dann südwestwärts am Nordwestufer entlang; Uferabstand ≥ 163 m (Nessie taucht 10–13 m seitlich auf).
  Kern 5,8 × 6 km, Umgebung 34 × 34 km (Great Glen, Hänge bis ~600 m). **`"creatures": ["nessie"]`** in der
  Gebietsdatei; export.py schreibt das Feld seit 30.11.2026 in course.json (nur Strecken mit dem Feld; App:
  `Course.creatures`, `NessieSystem`).
  Wahrzeichen (landmarks.py): neuer Typ `ruin_walls` für die Mauern von **Urquhart Castle** (Umfassungsmauer, Burgmauern,
  Torhaus, Gebäudereste aus OSM, je Punkt mit Bodenhöhe aus dem geglätteten Höhenmodell, ruinenhaft gezackte Kronen,
  Zinnen), dazu der **Grant Tower** als `tower` (11,5 m, drei Geschosse bis ~21 m, Ecktürmchen, ohne Dach).
  Verkehr Ausflugsschiffe, Motor- und Segelboote. standard 0,67 Mio. Dreiecke/19 MB, hoch 1,25 Mio./41 MB
  (`far_step_m` hoch 60).

