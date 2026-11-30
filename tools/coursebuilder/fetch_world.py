"""Holt offene Geodaten für Gebiete ausserhalb CH/DE nach dem Feld "fetch_world" der Gebietsdatei (Helfer: geofetch.py).

Das Gebiet rechnet in einem UTM-System ("crs", Regel siehe geofetch.py und docs/WELTWEIT.md); alles, was der Server
in einem anderen System liefert, wird hier umgerechnet. Ergebnis in data_dir: das Rohdaten-Layout der Pipeline
(dgm/, dgm_far/, bdom/, image_core/, image_far/, osm/, footprints/, copernicus/, fetch-log.json).

Gebietsdatei, Beispiel (Oxford, Grossbritannien):
  "crs": "EPSG:25830",
  "raster_dirs": {"alti_core": "dgm", "alti_far": "dgm_far"},
  "copernicus_tiles": [...]            (fehlt es, nennt fetch_world.py die passenden Namen)
  "fetch_world": {
    "dtm":     {"type": "wcs", "url": "...", "coverage": "...", "crs": "EPSG:27700", "nodata_below": -1e30,
                "source": "...", "licence": "..."},                       → dgm/dtm_E-N.tif (1 m, Kerngebiet)
    "dtm_far": {"type": "wcs", ... gleiche Quelle, "res": 4}            → dgm_far/ (4 m; ohne: nur Copernicus)
    "dsm":     {"type": "wcs", ...}                                      → bdom/dsm_E-N.tif (1 m, Kerngebiet)
    "ortho":   {"type": "synthetic"}                                     → später synth_ortho.py
               | {"type": "xyz", "url": ".../{z}/{x}/{y}.jpg", "zoom": 18, "res": 0.25}
               | {"type": "cog", "urls": [...], "res": 0.2}             → image_core/dop_E-N.tif
    "ortho_far": {"type": "sentinel2", "months": [6, 7, 5, 8], "years": [2025, 2024]}
               | {"type": "xyz", ..., "zoom": 15}                        → image_far/ (10 m bzw. 2 m)
    "buildings": {"type": "osm"}                                          → footprints/footprints.geojson
               | {"type": "osm", "supplement": {"type": "msbuildings", "urls": [".../quadkey=<qk>/part-….csv.gz"]}}
                 (OSM lückenhaft, z. B. Tigre: Microsoft Global ML Building Footprints, CDLA Permissive 2.0, ohne Überlappung)
               | {"type": "arcgis", "url": ".../FeatureServer/0", "height_field": "ALTURA", "base_field": "BASE"}
               | {"type": "file", "path": "...gpkg", "layer": "batiment", "height_field": "HAUTEUR"}
               | {"type": "file", "zip_url": ".../1261_GPKG.zip", "member": "OT_BUBD_A.gpkg", "path": "bdot10k/…gpkg",
                  "where": {"KATEGORIAISTNIENIA": "eksploatowany"}, "kind_field": "FSBUD"}
                 (Polen: BDOT10k-Budynki je Powiat von opendata.geoportal.gov.pl; Höhe aus NMPT − NMT)
               | {"type": "gsi"}  (Japan: GSI-Vektorkacheln experimental_bvmap z16, Layer building aus 基盤地図情報;
                  vollständiger als OSM, ohne Höhen → "footprint_defaults" mit kinds gsi_normal/gsi_sturdy/gsi_highrise)
               | {"type": "wfs", "url": ".../wfs/ows", "typename": "BDTOPO_V3:batiment", "height_field": "hauteur",
                  "levels_field": "nombre_d_etages", "where": {"etat_de_l_objet": "En service"},
                  "top_field": "altitude_maximale_toit", "base_field": "altitude_minimale_sol", "prefer_top": true,
                  "height_add_m": 2.0}
                 (BD TOPO: hauteur liegt im Median 2,3 m unter dem LiDAR-HD-First, Dach-max − Sol-min nur 0,2 m darüber
                  → prefer_top; ohne Dachhöhe hauteur + height_add_m; geprüft an 1595 Gebäuden in Vaires-sur-Marne)
  }
Frankreich (IGN Géoplateforme, Lambert-93 EPSG:2154 → UTM 31N EPSG:25831), Vorlage areas/vaires-sur-marne.json:
  "dtm"/"dsm"/"dtm_far": {"type": "wms", "url": "https://data.geopf.fr/wms-r/wms", "crs": "EPSG:2154",
                          "layer": "IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93" (bzw. _MNS_),
                          "fallback_layers": ["ELEVATION.ELEVATIONGRIDCOVERAGE.HIGHRES"]}   (RGE ALTI 1 m, wo LiDAR HD fehlt)
  "ortho": {"type": "wms", "layer": "HR.ORTHOIMAGERY.ORTHOPHOTOS", "res": 0.2, ...}       → image_core/dop_E-N.tif
  "ortho_far": {"type": "wms", ... "res": 2}                                                → image_far/wms_E-N.tif
Höhenquellen ("dtm", "dtm_far", "dsm") gibt es als
  "wms"  (WMS 1.3.0 GetMap mit FORMAT image/geotiff, siehe geofetch.wms_tiles: url, layer, crs, fallback_layers),
  "wcs"  (WCS 2.0.1, siehe geofetch.wcs_tiles: url, coverage, crs, native_res, axes, block_m),
  "cog"  ("urls": [...] oder "scheme": "kartverket" mit "product": "DTM1"/"DOM1", "bev_als", "usgs_1m" mit
          "product": <3DEP-Projekt>),
  "ept"  (nur "dsm": Lidar-Punktwolke im Entwine-Format, höchster Punkt je Zelle; USA ohne fertiges DSM, siehe
          geofetch.ept_dsm_tiles: url …/ept.json, max_depth),
  "xyz"  ("url", "zoom", "decode": "gsi_dem_png" | "terrarium" | "mapbox"),
  "arso_lidar" (Slowenien: ARSO-Lidar 2014/15 in 1-km-Blättern, "product": "dmr1" Geländemodell bzw. "dsm"
          Oberflächenmodell aus der Punktwolke GKOT, "blocks": ["b_36"] als Hinweis; siehe geofetch.arso_lidar_tiles;
          "dtm_far" kann mit "bounds_lv95" einen kleineren Ausschnitt als far_lv95 holen, Rest Copernicus),
  "arcgis_image" (ArcGIS ImageServer exportImage F32, siehe geofetch.arcgis_image_tiles: url, crs, native_res;
          Regione Lombardia DTM 5x5),
  "wcs10" (WCS 1.0.0 mit BBOX/RESX/RESY, auch geographisch, siehe geofetch.wcs10_tiles: url, coverage, crs,
          native_res; Geoscience Australia DEM 5 m aus LiDAR).
  "cog" mit "scheme": "linz" und "product": "nz-elevation/new-zealand/new-zealand/dem_1m" (bzw. dsm_1m): LINZ-Mosaik
          je NZTopo50-Blatt (Neuseeland, CC BY 4.0). Luftbild ("ortho") ebenso: {"type": "cog", "scheme": "linz",
          "product": "nz-imagery/<region>/<befliegung>@5000", "fallback_product": …, "res": 0.2} – die Kacheln
          werden je km-Kachel bestimmt, fehlende übersprungen.
Jede Quelle trägt "source" (Name), "licence" (Text für die Namensnennung) und optional "url_info"; sie landen in
fetch-log.json. OpenStreetMap kommt immer dazu: osm/overpass.json (Wasser, Brücken, Stege; fetch.py) und
osm/landcover.json (Flächennutzung, Wege, Gebäude im Kerngebiet; für synth_ortho.py und buildings_footprints.py).

Aufruf:  .venv/bin/python fetch_world.py areas/<gebiet>.json
         .venv/bin/python fetch_world.py areas/<gebiet>.json --skip-osm       # nur Höhen/Luftbild/Gebäude (Overpass gestört)
         "osm_split": 3 in der Gebietsdatei holt osm/landcover.json in 3 × 3 Teilen (grosse Städte, z. B. Wien)
         .venv/bin/python fetch_world.py areas/<gebiet>.json --trees-inputs   # nach prepare.py: chm.tif, ortho_core.tif
"""
import json
import sys
from pathlib import Path

import numpy as np
from shapely.geometry import mapping

import geofetch as gf
from geofetch import Grid, log_source


def landcover_query(area):
    b = gf.bounds_in(area.get("buildings_lv95", area["core_lv95"]), area["crs"], "EPSG:4326")
    c = gf.bounds_in(area["core_lv95"], area["crs"], "EPSG:4326")
    bb = f"{b[1]:.5f},{b[0]:.5f},{b[3]:.5f},{b[2]:.5f}"
    cb = f"{c[1]:.5f},{c[0]:.5f},{c[3]:.5f},{c[2]:.5f}"
    return f"""[out:json][timeout:300];
(
  way["building"]({bb}); relation["building"]({bb});
  nwr["landuse"]({cb}); nwr["natural"]({cb}); nwr["leisure"]({cb});
  nwr["amenity"~"^(parking|school|university|college|grave_yard|marketplace|boat_rental)$"]({cb});
  way["highway"]({cb}); way["area:highway"]({cb}); way["railway"]({cb}); way["waterway"]({cb});
  nwr["man_made"~"^(pier|bridge|quay|breakwater|wastewater_plant|works)$"]({cb});
  way["barrier"~"^(wall|hedge|retaining_wall)$"]({cb});
  nwr["place"~"^(islet|island)$"]({cb});
);
out geom;"""


def landcover(area, root):
    """osm/landcover.json holen; mit "osm_split": n in n × n Teilen (grosse Stadtgebiete wie Wien überlasten Overpass
    mit einer Abfrage: 504/Zeitüberschreitung), Teile in osm/landcover_parts/, zusammengeführt ohne Doppelte."""
    dest = root / "osm" / "landcover.json"
    n = int(area.get("osm_split", 1))
    if n <= 1 or dest.exists():
        return gf.overpass(landcover_query(area), dest)
    c = area["core_lv95"]
    b = area.get("buildings_lv95", c)
    els, seen = [], set()
    for i in range(n):
        for j in range(n):
            def part(bb):
                w, h = (bb[2] - bb[0]) / n, (bb[3] - bb[1]) / n
                return [bb[0] + i * w, bb[1] + j * h, bb[0] + (i + 1) * w, bb[1] + (j + 1) * h]
            d = gf.overpass(landcover_query(dict(area, core_lv95=part(c), buildings_lv95=part(b))),
                            root / "osm" / "landcover_parts" / f"p{i}{j}.json", tries=8)
            for e in d["elements"]:
                if (e["type"], e["id"]) not in seen:
                    seen.add((e["type"], e["id"]))
                    els.append(e)
            print(f"landcover Teil {i}{j}: {len(d['elements'])} Objekte, gesamt {len(els)}", flush=True)
    dest.write_text(json.dumps({"elements": els}))
    return {"elements": els}


def osm_footprints(area, root):
    """Gebäudeumrisse aus osm/landcover.json → Liste (Polygon im Gebietssystem, Eigenschaften)."""
    from shapely.ops import unary_union
    from common import _rings, _xy, to_proj
    from shapely.geometry import Polygon
    tr = to_proj(area)
    els = json.loads((root / "osm" / "landcover.json").read_text())["elements"]
    out = []
    for el in els:
        t = el.get("tags", {})
        if "building" not in t or t.get("building") in ("no", "roof", "bridge", "construction") or \
                t.get("location") == "underground":
            continue
        if el["type"] == "way" and "geometry" in el:
            pts = _xy(el["geometry"], tr)
            if len(pts) < 4 or pts[0] != pts[-1]:
                continue
            g = Polygon(pts).buffer(0)
        elif el["type"] == "relation":
            outer = [_xy(m["geometry"], tr) for m in el.get("members", []) if m.get("role") == "outer" and
                     "geometry" in m]
            inner = [_xy(m["geometry"], tr) for m in el.get("members", []) if m.get("role") == "inner" and
                     "geometry" in m]
            g = unary_union(_rings(outer)) if outer else None
            if g is None or g.is_empty:
                continue
            if inner:
                g = g.difference(unary_union(_rings(inner)))
            g = g.buffer(0)
        else:
            continue
        out.append((g, {"osm": f"{el['type']}/{el['id']}", "kind": t.get("building"), "height": t.get("height"),
                        "levels": t.get("building:levels"), "min_height": t.get("min_height"),
                        "roof_shape": t.get("roof:shape"), "roof_levels": t.get("roof:levels"),
                        "roof_colour": t.get("roof:colour"), "source": "osm"}))
    return out


def ms_supplement(area, cfg, root, items):
    """Gebäudeumrisse aus Microsoft Global ML Building Footprints (CDLA Permissive 2.0) ergänzen, wo OSM lückenhaft ist (Tigre:
    OSM 1965, Microsoft 6724 Umrisse im Kern). "supplement": {"type": "msbuildings", "urls": [<quadkey-Datei
    .csv.gz aus dataset-links.csv>]}; je Zeile ein GeoJSON-Feature (WGS84, height −1 = unbekannt). Übernommen wird
    nur, was keinen vorhandenen Umriss schneidet (OSM hat Vorrang)."""
    import gzip
    from pyproj import Transformer
    from shapely.geometry import shape as sshape
    from shapely.ops import transform as stransform
    from shapely.strtree import STRtree
    lon0, lat0, lon1, lat1 = gf.bounds_in(area.get("buildings_lv95", area["core_lv95"]), area["crs"], "EPSG:4326")
    tr = Transformer.from_crs(4326, area["crs"], always_xy=True)
    tree = STRtree([g for g, _ in items]) if items else None
    out = []
    for url in cfg["urls"]:
        dest = root / "msbuildings" / url.rstrip("/").split("/")[-2].replace("quadkey=", "") / "part.csv.gz"
        gf.download(url, dest)
        for line in gzip.open(dest, "rt"):
            i = line.find("[[[")
            lo, la = map(float, line[i + 3:line.find("]", i)].split(","))
            if not (lon0 < lo < lon1 and lat0 < la < lat1):
                continue
            f = json.loads(line)
            g = stransform(tr.transform, sshape(f["geometry"])).buffer(0)
            if g.is_empty or (tree is not None and len(tree.query(g, predicate="intersects"))):
                continue
            h = f["properties"].get("height", -1)
            out.append((g, {"kind": "yes", "height": h if h and h > 0 else None, "levels": None,
                            "source": "msbuildings"}))
    log_source(root, {"source": "Microsoft Global ML Building Footprints", "role": "buildings (Ergänzung)",
                      "url": "https://github.com/microsoft/GlobalMLBuildingFootprints",
                      "licence": "CDLA Permissive 2.0 (https://cdla.dev/permissive-2-0/)", "count": len(out)})
    print(f"msbuildings: {len(out)} Umrisse ergänzt", flush=True)
    return items + out


def save_footprints(root, items, crs, source):
    feats = []
    for g, p in items:
        for part in (g.geoms if g.geom_type == "MultiPolygon" else [g]):
            if part.is_empty or part.area < 4:
                continue
            feats.append({"type": "Feature", "properties": p, "geometry": mapping(part)})
    f = root / "footprints" / "footprints.geojson"
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(json.dumps({"type": "FeatureCollection", "crs_area": crs, "source": source, "features": feats}))
    print(f"footprints: {len(feats)} Umrisse ({source}) → {f}", flush=True)


def zip_member(root, cfg):
    """Datei aus einem ZIP-Download (z. B. BDOT10k-GeoPackage je Powiat): "zip_url" nach <data_dir>/<Ordner von
    "path"> laden, die Datei, deren Name auf "member" endet, nach "path" (relativ zu data_dir) entpacken."""
    import zipfile
    dest = root / cfg["path"]
    if not dest.exists():
        z = dest.parent / Path(cfg["zip_url"]).name
        gf.download(cfg["zip_url"], z)
        with zipfile.ZipFile(z) as zf:
            name = next(n for n in zf.namelist() if n.endswith(cfg["member"]))
            tmp = dest.with_suffix(".part")
            tmp.write_bytes(zf.read(name))
            tmp.rename(dest)
    return dest


def ext_footprints(area, cfg, root=None):
    """Umrisse aus ArcGIS oder Datei (GeoPackage/GML/GeoJSON, optional aus einem ZIP-Download: "zip_url", "member",
    "path" relativ zu data_dir) mit Höhenfeldern → Gebietssystem; "where" filtert nach Feldwerten."""
    import shapely
    from pyproj import Transformer
    from shapely.ops import transform as stransform
    bounds = area.get("buildings_lv95", area["core_lv95"])
    crs = area["crs"]
    hf, bf, tf, lf = cfg.get("height_field"), cfg.get("base_field"), cfg.get("top_field"), cfg.get("levels_field")
    items = []
    if cfg["type"] in ("arcgis", "wfs"):
        if cfg["type"] == "arcgis":
            feats = gf.arcgis_features(cfg["url"], bounds, crs, where=cfg.get("where", "1=1"))
        else:
            feats = gf.wfs_features(cfg["url"], cfg["typename"], bounds, crs, native_crs=cfg.get("native_crs"))
            for k, v in (cfg.get("where") or {}).items():
                feats = [f for f in feats if (f.get("properties") or {}).get(k) == v]
        # "native_crs" (WFS, z. B. 3D BAG in EPSG:28992): Antwort in diesem System statt lon/lat
        tr = Transformer.from_crs(cfg.get("native_crs", 4326), crs, always_xy=True)
        for f in feats:
            if not f.get("geometry"):
                continue
            g = stransform(tr.transform, shapely.force_2d(shapely.geometry.shape(f["geometry"]))).buffer(0)
            items.append((g, f.get("properties") or {}))
    else:
        import pyogrio
        path = zip_member(root, cfg) if cfg.get("zip_url") else cfg["path"]
        info = pyogrio.read_info(path, layer=cfg.get("layer"))
        src_crs = cfg.get("crs") or info["crs"]
        b = gf.bounds_in(bounds, crs, src_crs)
        meta, _, geom, fields = pyogrio.raw.read(path, layer=cfg.get("layer"), bbox=b)
        names = list(meta["fields"])
        tr = Transformer.from_crs(src_crs, crs, always_xy=True)
        for i, w in enumerate(geom):
            g = shapely.from_wkb(w)
            g = shapely.force_2d(g)
            g = stransform(tr.transform, g).buffer(0)
            items.append((g, {n: (fields[k][i].item() if hasattr(fields[k][i], "item") else fields[k][i])
                              for k, n in enumerate(names)}))
        for k, v in (cfg.get("where") or {}).items():
            items = [(g, p) for g, p in items if p.get(k) == v]
    out = []
    for g, p in items:
        def num(k):
            try:
                return float(p[k]) if k and p.get(k) not in (None, "") else None
            except (TypeError, ValueError):
                return None
        h = num(hf)
        top = num(tf) - num(bf) if tf and bf and num(tf) is not None and num(bf) is not None else None
        if cfg.get("prefer_top") and top is not None and top > 1.0:
            h = top  # z. B. BD TOPO: altitude_maximale_toit − altitude_minimale_sol = First (hauteur ≈ Traufe)
        elif h is not None:
            h += float(cfg.get("height_add_m", 0.0))
        elif top is not None:
            h = top
        out.append((g, {"height": h, "levels": num(lf), "kind": p.get(cfg.get("kind_field", "")) or "yes",
                        "source": cfg["type"], **{k: p.get(k) for k in cfg.get("keep_fields", [])}}))
    return out


def apply_levels(folder, files, levels):
    """Tonwertkorrektur je Kanal für Luftbildkacheln mit Farbstich (Piemont ICE 2010: Blau-/Türkisstich; neu
    30.11.2026). levels: {"in": [[r0, r1], [g0, g1], [b0, b1]], "out": [[…], …]} – lineare Abbildung je Kanal (aus den
    10/90-%-Perzentilen über Land gegen Sentinel-2). Jede Kachel wird nur einmal umgerechnet (levels.json im Ordner)."""
    import rasterio
    mark = Path(folder) / "levels.json"
    done = json.loads(mark.read_text()) if mark.exists() else {}
    key = json.dumps(levels, sort_keys=True)
    for f in files:
        f = Path(f)
        if done.get(f.name) == key:
            continue
        if f.name in done:
            raise SystemExit(f"{f}: andere Tonwertkorrektur schon angewendet – Kachel löschen und neu holen")
        with rasterio.open(f) as src:
            img = src.read().astype(np.float32)
            prof = src.profile
        for c in range(3):
            (i0, i1), (o0, o1) = levels["in"][c], levels["out"][c]
            img[c] = (img[c] - i0) * (o1 - o0) / (i1 - i0) + o0
        with rasterio.open(f, "w", **prof) as dst:
            dst.write(np.clip(img, 0, 255).astype(np.uint8))
        done[f.name] = key
        mark.write_text(json.dumps(done))
    print(f"  Tonwertkorrektur: {len(files)} Kacheln", flush=True)


def fetch_height(name, cfg, area, root, bounds, res, out_dir, prefix):
    crs = area["crs"]
    t = cfg["type"]
    if t == "wcs":
        files = gf.wcs_tiles(cfg, bounds, crs, root / out_dir, res, prefix)
    elif t == "wms":
        files = gf.wms_tiles(cfg, bounds, crs, root / out_dir, res, prefix)
    elif t == "cog":
        urls = cfg.get("urls") or gf.TILE_SCHEMES[cfg["scheme"]](bounds, crs, cfg.get("product", "DTM1"))
        files = gf.cog_tiles(urls, bounds, crs, root / out_dir, res, prefix, nodata=cfg.get("nodata"))
    elif t == "arso_lidar":
        files = gf.arso_lidar_tiles(cfg, bounds, crs, root / out_dir, res, prefix, cache_dir=root / "arso_cache")
    elif t == "arcgis_image":
        files = gf.arcgis_image_tiles(cfg, bounds, crs, root / out_dir, res, prefix)
    elif t == "wcs10":
        files = gf.wcs10_tiles(cfg, bounds, crs, root / out_dir, res, prefix)
    elif t == "ept":
        files = gf.ept_dsm_tiles(cfg, bounds, crs, root / out_dir, res, prefix, cache_dir=root / "ept_cache",
                                 fill_dir=root / "dgm")
    elif t == "xyz":
        files = []
        tile = 1000 if res <= 1.0 else 4000
        for te, tn in gf.km_tiles(bounds, tile):
            dest = root / out_dir / f"{prefix}_{te}-{tn}.tif"
            if not dest.exists():
                g = gf.tile_grid(te, tn, res, crs, tile)
                z = gf.xyz_read(cfg["url"], cfg["zoom"], g, root / "xyz_cache" / name, decode=cfg["decode"])
                gf.write_tif(dest, np.where(np.isnan(z), gf.NODATA, z).astype(np.float32), g, nodata=gf.NODATA)
            files.append(dest)
    else:
        raise SystemExit(f"{name}: unbekannter Typ {t}")
    log_source(root, {"source": cfg.get("source", name), "role": name, "url": cfg.get("url_info", cfg.get("url")),
                      "licence": cfg.get("licence", "?"), "res_m": res, "tiles": len(files)})
    print(f"{name}: {len(files)} Kacheln → {root / out_dir}", flush=True)


def main(area_file, skip_osm=False):
    area = json.loads(Path(area_file).read_text())
    crs = area["crs"]
    root = (Path.cwd() / area["data_dir"]).resolve()
    root.mkdir(parents=True, exist_ok=True)
    cfg = area.get("fetch_world", {})
    core, far = tuple(area["core_lv95"]), tuple(area["far_lv95"])

    # Copernicus GLO-30 (Lücken im Höhenmodell, Umgebung)
    want = gf.copernicus_tiles(gf.bounds_in(far, crs, "EPSG:4326"))
    if sorted(area.get("copernicus_tiles", [])) != sorted(want):
        print(f"Hinweis: \"copernicus_tiles\": {json.dumps(want)} in die Gebietsdatei (prepare.py liest sie dort)")
    for t in want:
        new = gf.download(gf.COPERNICUS.format(t=t), root / "copernicus" / f"{t}.tif")
        print(f"copernicus {t}: {'neu' if new else ('fehlt (Meer)' if new is None else 'vorhanden')}", flush=True)
    log_source(root, {"source": "Copernicus DEM GLO-30 (AWS Open Data)", "tiles": want,
                      "url": "https://registry.opendata.aws/copernicus-dem/", "licence": gf.LIC_COPERNICUS_DEM})

    # OpenStreetMap: Wasser/Brücken/Stege wie fetch.py, dazu Flächennutzung und Gebäude
    import fetch as fetch_mod
    for k in range(0 if skip_osm else 6):
        fetch_mod.OVERPASS = gf.OVERPASS_MIRRORS[k % len(gf.OVERPASS_MIRRORS)]
        fetch_mod.UA = gf.UA
        try:
            fetch_mod.fetch_osm(area, root)
            break
        except Exception as ex:  # noqa: BLE001
            print(f"osm: {ex} – neuer Versuch", flush=True)
            import time
            time.sleep(30 * (k + 1))
    if not skip_osm:
        landcover(area, root)
    log_source(root, {"source": "OpenStreetMap (Overpass API)", "url": "https://www.openstreetmap.org/copyright",
                      "licence": gf.LIC_OSM})

    if "dtm" in cfg:
        fetch_height("dtm", cfg["dtm"], area, root, core, 1.0, "dgm", "dtm")
    if "dsm" in cfg:
        fetch_height("dsm", cfg["dsm"], area, root, core, 1.0, "bdom", "dsm")

    of = cfg.get("ortho_far", {"type": "sentinel2"})
    dest = root / "image_far" / ("s2_far.tif" if of["type"] == "sentinel2" else "xyz_far.tif")
    if of["type"] == "wms":
        res = float(of.get("res", 2.0))
        files = gf.wms_tiles(of, far, crs, root / "image_far", res, "wms", rgb=True)
        log_source(root, {"source": of.get("source", "wms"), "role": "ortho_far", "url": of.get("url_info", of["url"]),
                          "licence": of.get("licence", "?"), "res_m": res, "tiles": len(files)})
        print(f"image_far: {len(files)} Blöcke", flush=True)
    elif not dest.exists():
        if of["type"] == "sentinel2":
            g = Grid(far, 10.0, crs)
            rgb, used = gf.s2_far(g, root / "s2_cache", months=tuple(of.get("months", (6, 7, 5, 8))),
                                  years=of.get("years"), max_scenes=int(of.get("max_scenes", 4)),
                                  n_rate=int(of.get("n_rate", 12)), greedy=bool(of.get("greedy", False)),
                                  max_cloud=int(of.get("max_cloud", 20)))
            gf.write_tif(dest, rgb, g)
            log_source(root, {"source": "Sentinel-2 L2A (Copernicus, Earth Search STAC sentinel-2-c1-l2a)",
                              "role": "ortho_far", "scenes": used, "url": gf.STAC_SEARCH,
                              "licence": f"Contains modified Copernicus Sentinel data {used[0]['datetime'][:4]}"})
        else:
            g = Grid(far, float(of.get("res", 2.0)), crs)
            gf.write_tif(dest, gf.xyz_read(of["url"], of["zoom"], g, root / "xyz_cache" / "ortho_far"), g)
            log_source(root, {"source": of.get("source", "xyz"), "role": "ortho_far", "url": of["url"],
                              "licence": of.get("licence", "?")})
        print(f"image_far: {dest}", flush=True)

    if "dtm_far" in cfg:
        c = {**cfg["dtm"], **cfg["dtm_far"]} if cfg["dtm_far"].get("same_as_dtm", True) and "dtm" in cfg \
            else cfg["dtm_far"]
        fetch_height("dtm_far", c, area, root, tuple(cfg["dtm_far"].get("bounds_lv95", far)),
                     float(cfg["dtm_far"].get("res", 4.0)), "dgm_far", "dtm")

    oc = cfg.get("ortho", {"type": "synthetic"})
    if oc["type"] == "wms":
        res = float(oc.get("res", 0.2))
        files = gf.wms_tiles(oc, core, crs, root / "image_core", res, "dop", rgb=True, tile=1000)
        if oc.get("levels"):
            apply_levels(root / "image_core", files, oc["levels"])
        log_source(root, {"source": oc.get("source", "wms"), "role": "ortho", "url": oc.get("url_info", oc["url"]),
                          "licence": oc.get("licence", "?"), "res_m": res, "tiles": len(files)})
        print(f"image_core: {len(files)} km-Kacheln", flush=True)
    elif oc["type"] in ("xyz", "cog"):
        res = float(oc.get("res", 0.25))
        n = 0
        for te, tn in gf.km_tiles(core):
            d = root / "image_core" / f"dop_{te}-{tn}.tif"
            if d.exists():
                continue
            g = gf.tile_grid(te, tn, res, crs)
            if oc["type"] == "xyz":
                img = gf.xyz_read(oc["url"], oc["zoom"], g, root / "xyz_cache" / "ortho")
            else:
                img = np.zeros((3, *g.shape), np.uint8)
                urls = oc.get("urls") or gf.TILE_SCHEMES[oc["scheme"]](g.bounds, crs, oc["product"])
                if oc.get("fallback_product"):  # z. B. LINZ: Stadtbefliegung, Lücken aus der Regionsbefliegung
                    urls = urls + gf.TILE_SCHEMES[oc["scheme"]](g.bounds, crs, oc["fallback_product"])
                for u in urls:
                    try:
                        part = gf.cog_read(u, g, bands=[1, 2, 3], dtype=np.uint8)
                    except Exception as ex:  # noqa: BLE001  (Kachel fehlt am Rand der Befliegung)
                        if oc.get("scheme"):
                            continue
                        raise ex
                    m = (img.max(axis=0) == 0) & (part.max(axis=0) > 0)
                    img[:, m] = part[:, m]
            gf.write_tif(d, img, g, rgb_jpeg=True)
            n += 1
        log_source(root, {"source": oc.get("source", oc["type"]), "role": "ortho", "url": oc.get("url_info"),
                          "licence": oc.get("licence", "?"), "res_m": res})
        print(f"image_core: {n} neue km-Kacheln", flush=True)
    else:
        print("image_core: synthetisch – nach buildings_footprints.py: synth_ortho.py", flush=True)

    bc = cfg.get("buildings", {"type": "osm"})
    if not (root / "footprints" / "footprints.geojson").exists():
        if bc["type"] == "osm":
            items = osm_footprints(area, root)
            src = "OpenStreetMap"
            if bc.get("supplement", {}).get("type") == "msbuildings":
                items = ms_supplement(area, bc["supplement"], root, items)
                src += " + Microsoft Global ML Building Footprints"
            save_footprints(root, items, crs, src)
        elif bc["type"] == "gsi":
            b = area.get("buildings_lv95", area["core_lv95"])
            save_footprints(root, gf.gsi_buildings(b, crs, root / "gsi_bvmap", zoom=int(bc.get("zoom", 16))), crs,
                            bc.get("source", "GSI Vector Tiles (building)"))
            log_source(root, {"source": bc.get("source", "GSI"), "role": "buildings", "url": bc.get("url_info"),
                              "licence": bc.get("licence", "?")})
        else:
            save_footprints(root, ext_footprints(area, bc, root), crs, bc.get("source", bc["type"]))
            log_source(root, {"source": bc.get("source", bc["type"]), "role": "buildings",
                              "url": bc.get("url_info", bc.get("url")), "licence": bc.get("licence", "?")})


if __name__ == "__main__":
    a = sys.argv[1]
    if "--trees-inputs" in sys.argv:
        gf.trees_inputs(json.loads(Path(a).read_text()))
    else:
        main(a, skip_osm="--skip-osm" in sys.argv)
