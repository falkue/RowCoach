#!/usr/bin/env python3
"""Prüft vor einem Store-Archiv, dass jede Standardstrecke (courses/bundled.json) ihre 3D-Szene im Bundle-Ordner hat.

Die USDZ-Szenen sind gitignored und kommen nicht mit einem GitHub-Klon (Build 10 und 11 gingen ohne Szenen raus:
„No 3D landscape installed“). Aufruf aus dem Repo-Wurzelordner:

    python3 tools/check_bundled_scenes.py                 # prüft App/Courses
    python3 tools/check_bundled_scenes.py <App>.app/Courses   # prüft ein fertiges Archiv

Exit 1 mit Liste der fehlenden Dateien, sonst Zusammenfassung (Strecken, USDZ, MB). Erwartet: 17 Strecken, 16 USDZ, ~594 MB.
Fehlende Szenen holen (Mac):
    rsync -a spark:Projects/Software/RowCoach/App/Courses/<ordner>/ App/Courses/<ordner>/
"""
import json
import os
import sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
courses_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "App", "Courses")
bundled = json.load(open(os.path.join(root, "courses", "bundled.json")))["bundled"]

missing, scenes = [], set()
for cid in bundled:
    cj = os.path.join(courses_dir, cid, "course.json")
    if not os.path.exists(cj):
        missing.append(f"{cid}/course.json")
        continue
    scene = json.load(open(cj)).get("scene", "scene-{quality}.usdz").replace("{quality}", "standard")
    rel = scene if "/" in scene else f"{cid}/{scene}"
    path = os.path.join(courses_dir, rel)
    if not os.path.exists(path) or os.path.getsize(path) < 100_000:
        missing.append(rel)
    else:
        scenes.add(os.path.normpath(path))
    # Stadtlicht-Atlanten (light_variants, z. B. zuerichsee-unteres-becken/light-ambient-standard) gehören zur Szene
    for var in (json.load(open(cj)).get("light_variants") or {}).values():
        tex = var.get("textures", "").replace("{quality}", "standard")
        if tex and not os.path.isdir(os.path.join(courses_dir, tex)):
            missing.append(tex + "/")

size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(courses_dir) for f in fs)
if missing:
    print(f"FEHLER: {len(missing)} Szenen fehlen in {courses_dir}:")
    for m in missing:
        print("  -", m)
    sys.exit(1)
print(f"OK: {len(bundled)} Strecken, {len(scenes)} USDZ-Szenen, Courses {size / 1e6:.0f} MB")
