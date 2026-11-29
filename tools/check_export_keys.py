#!/usr/bin/env python3
"""Prüft, ob der Datenexport alle gespeicherten Einstellungen der App kennt (docs/EXPORT.md).

    python3 tools/check_export_keys.py

Sucht im App-Code (App/RowCoach) alle UserDefaults-Schlüssel (`@AppStorage("…")`, `forKey: "…"`, Konstanten wie
`static let fooKey = "…"`) und vergleicht sie mit `ExportKeys` im Kit (exportiert oder mit Grund ausgelassen).
Rückgabewert 1, wenn ein Schlüssel in keiner der beiden Listen steht.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = ROOT / "App" / "RowCoach"
KEYS = ROOT / "App" / "RowCoachKit" / "Sources" / "RowCoachKit" / "Export" / "ExportKeys.swift"
KIT_KEYS = [ROOT / "App" / "RowCoachKit" / "Sources" / "RowCoachKit" / "Avatar" / "RowerProfile.swift"]

PATTERNS = [
    re.compile(r'@AppStorage\("([^"]+)"'),
    re.compile(r'(?:forKey|object\(forKey|bool\(forKey|integer\(forKey|double\(forKey|string\(forKey|data\(forKey'
               r'|stringArray\(forKey|dictionary\(forKey):\s*"([^"]+)"'),
    re.compile(r'static\s+(?:nonisolated\s+)?let\s+\w*[Kk]ey\w*\s*=\s*"([^"]+)"'),
    re.compile(r'(?:private\s+)?static\s+let\s+\w+Key\s*=\s*"([^"]+)"\s*,\s*\w+Key\s*=\s*"([^"]+)"\s*,\s*\w+Key\s*=\s*"([^"]+)"'),
]


def app_keys():
    found = {}
    for f in list(APP.rglob("*.swift")) + KIT_KEYS:
        text = f.read_text(encoding="utf-8")
        for p in PATTERNS:
            for m in p.finditer(text):
                for k in m.groups():
                    if k:
                        found.setdefault(k, f.relative_to(ROOT))
    return found


def export_keys():
    text = KEYS.read_text(encoding="utf-8")
    return set(re.findall(r'"([^"]+)"', text))


def main():
    known = export_keys()
    missing = {k: f for k, f in app_keys().items() if k not in known}
    if missing:
        print(f"{len(missing)} UserDefaults-Schlüssel fehlen in ExportKeys (exportieren oder in `omitted` begründen):")
        for k, f in sorted(missing.items()):
            print(f"  {k!r}  ({f})")
        sys.exit(1)
    print(f"OK: alle Schlüssel der App sind in ExportKeys ({len(known)} Einträge).")


if __name__ == "__main__":
    main()
