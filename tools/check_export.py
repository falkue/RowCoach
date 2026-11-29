#!/usr/bin/env python3
"""Prüft eine Exportdatei von RowCoach (Einstellungen → Daten, docs/EXPORT.md).

    python3 tools/check_export.py RowCoach-Export-2026-11-29.zip

Prüft: ZIP lesbar (zipfile, CRC), Pflichtdateien, JSON gegen das mitgelieferte Schema (wenn das Paket `jsonschema`
installiert ist, sonst nur Pflichtfelder der obersten Ebene), CSV-Dateien (Kopfzeile, Spaltenzahl, Zahlen mit Punkt),
TCX (wohlgeformtes XML) und dass jede Fahrt ihre Messpunkte vollständig in JSON und CSV hat. Läuft auch im Kit-Test
`ExportTests.testPythonCheckScript`. Ausgabe deutsch, Rückgabewert 0 = alles in Ordnung.
"""
import csv
import io
import json
import sys
import zipfile
import xml.etree.ElementTree as ET

REQUIRED = ["README.md", "rowcoach-export.json", "rowcoach-export.schema.json", "workouts.csv"]


def fail(msg):
    print("FEHLER:", msg)
    sys.exit(1)


def main(path):
    z = zipfile.ZipFile(path)
    bad = z.testzip()
    if bad:
        fail(f"CRC falsch: {bad}")
    names = set(z.namelist())
    for n in REQUIRED:
        if n not in names:
            fail(f"{n} fehlt")
    data = json.load(z.open("rowcoach-export.json"))
    schema = json.load(z.open("rowcoach-export.schema.json"))
    try:
        import jsonschema
        validator = jsonschema.Draft202012Validator(schema, format_checker=jsonschema.FormatChecker())
        errors = sorted(validator.iter_errors(data), key=lambda e: list(e.path))
        if errors:
            for e in errors[:10]:
                print(" ", "/".join(map(str, e.path)), e.message)
            fail(f"{len(errors)} Schemafehler")
        from importlib.metadata import version
        print(f"Schema: gültig (jsonschema {version('jsonschema')})")
    except ImportError:
        for k in schema["required"]:
            if k not in data:
                fail(f"Pflichtfeld {k} fehlt")
        print("Schema: jsonschema nicht installiert, nur Pflichtfelder geprüft")
    if data["format"] != "rowcoach-export":
        fail("format")
    workouts = data["workouts"]
    if data["overview"]["workoutCount"] != len(workouts):
        fail("overview.workoutCount stimmt nicht")

    overview = list(csv.DictReader(io.TextIOWrapper(z.open("workouts.csv"), encoding="utf-8")))
    if len(overview) != len(workouts):
        fail("workouts.csv: Zeilenzahl")
    if [r["id"] for r in overview] != [w["id"] for w in workouts]:
        fail("workouts.csv: Reihenfolge/ids")

    for w in workouts:
        f = w.get("samplesFile")
        if f:
            if f not in names:
                fail(f"{f} fehlt")
            rows = list(csv.reader(io.TextIOWrapper(z.open(f), encoding="utf-8")))
            header, body = rows[0], rows[1:]
            if header[:3] != ["timestamp", "time_s", "distance_m"]:
                fail(f"{f}: Kopfzeile {header}")
            if len(body) != w["sampleCount"]:
                fail(f"{f}: {len(body)} Zeilen statt {w['sampleCount']}")
            if "samples" in w and len(w["samples"]) != w["sampleCount"]:
                fail(f"{w['id']}: JSON hat {len(w['samples'])} Messpunkte statt {w['sampleCount']}")
            for r in body[:50]:
                if len(r) != len(header):
                    fail(f"{f}: Spaltenzahl")
                float(r[1]), float(r[2])
                for i, c in enumerate(header):
                    if c == "power_w":
                        int(r[i])
            if "samples" in w:
                for r, s in zip(body, w["samples"]):
                    if abs(float(r[1]) - s["time_s"]) > 0.01 or int(r[4]) != s["power_w"]:
                        fail(f"{f}: CSV und JSON verschieden")
        t = w.get("tcxFile")
        if t:
            if t not in names:
                fail(f"{t} fehlt")
            root = ET.fromstring(z.read(t))
            ns = {"t": "http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2"}
            points = root.findall(".//t:Trackpoint", ns)
            if not points:
                fail(f"{t}: keine Trackpoints")
    print(f"OK: {len(workouts)} Fahrten, {len(names)} Dateien")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    main(sys.argv[1])
