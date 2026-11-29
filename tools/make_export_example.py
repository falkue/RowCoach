#!/usr/bin/env python3
"""Erzeugt docs/export-beispiel/ aus dem synthetischen Testexport (keine echten Daten).

    cd App/RowCoachKit && flock /tmp/rowcoach-heavy.lock swift test --filter ExportTests/testPackageRoundTrip
    python3 tools/make_export_example.py            # liest $TMPDIR/rowcoach-export-test.zip

Schreibt README.md und Schema unverändert, das JSON gekürzt (je Fahrt die ersten 5 Messpunkte und RR-Intervalle,
Leistungskurve auf 4 Punkte), workouts.csv und die ersten 30 Zeilen einer Sekunden-CSV.
"""
import json
import pathlib
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "export-beispiel"


def main(path):
    z = zipfile.ZipFile(path)
    OUT.mkdir(parents=True, exist_ok=True)
    for name in ["README.md", "rowcoach-export.schema.json", "workouts.csv"]:
        (OUT / name).write_bytes(z.read(name))
    data = json.loads(z.read("rowcoach-export.json"))
    for w in data["workouts"]:
        if "samples" in w:
            w["samples"] = w["samples"][:5]
        if "rrIntervals_s" in w:
            w["rrIntervals_s"] = w["rrIntervals_s"][:3]
        if "metrics" in w:
            w["metrics"]["powerCurve"] = w["metrics"]["powerCurve"][:4]
    data["_note"] = ("Shortened example with synthetic data: samples, RR intervals and power curves are cut; "
                     "sampleCount gives the full length. Not a valid export (sample counts do not match).")
    (OUT / "rowcoach-export.gekuerzt.json").write_text(
        json.dumps(data, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    csv_name = next(w["samplesFile"] for w in data["workouts"] if w.get("phases") and w.get("samplesFile"))
    lines = z.read(csv_name).decode("utf-8").splitlines()[:31]
    (OUT / pathlib.Path(csv_name).name.replace(".csv", ".gekuerzt.csv")).write_text("\n".join(lines) + "\n",
                                                                                   encoding="utf-8")
    print("geschrieben:", sorted(p.name for p in OUT.iterdir()))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else str(pathlib.Path(tempfile.gettempdir()) / "rowcoach-export-test.zip"))
