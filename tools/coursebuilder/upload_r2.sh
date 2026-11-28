#!/usr/bin/env bash
# Strecken-Katalog (dist/courses, erzeugt von publish_catalog.py) nach Cloudflare R2 hochladen.
# Bucket „rowcoach-courses“, öffentlich über https://courses.rowcoach.uk (docs/STRECKEN-SERVER.md).
# Zugang: rclone-Remote „r2-rowcoach“ in ~/.config/rclone/rclone.conf (chmod 600, nie ins Repo).
#
#   tools/coursebuilder/upload_r2.sh            # hochladen (nur Neues/Geändertes), Katalog zuletzt
#   tools/coursebuilder/upload_r2.sh --dry-run  # nur anzeigen
#   tools/coursebuilder/upload_r2.sh --prune    # danach Dateien löschen, die nicht mehr in dist/courses liegen
set -euo pipefail
RCLONE="${RCLONE:-$HOME/.local/bin/rclone}"
REMOTE="${R2_REMOTE:-r2-rowcoach}:rowcoach-courses"
SRC="$(cd "$(dirname "$0")/../.." && pwd)/dist/courses"
DRY=(); PRUNE=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=(--dry-run) ;;
    --prune) PRUNE=1 ;;
    *) echo "unbekannte Option: $a" >&2; exit 2 ;;
  esac
done
[ -f "$SRC/catalog.json" ] || { echo "fehlt: $SRC/catalog.json (publish_catalog.py laufen lassen)" >&2; exit 1; }
COMMON=(--transfers 8 --checkers 16 --s3-upload-cutoff 200M --s3-chunk-size 64M --stats 30s --stats-one-line "${DRY[@]}")

# Dateien und Vorschaubilder ändern sich nie unter demselben Pfad → lange cachen
for d in files previews; do
  "$RCLONE" copy "$SRC/$d" "$REMOTE/$d" "${COMMON[@]}" --header-upload "Cache-Control: public, max-age=86400"
done
# Manifeste und Katalog kurz cachen; Katalog als Letztes, damit er nie auf fehlende Dateien zeigt
"$RCLONE" copy "$SRC/packages" "$REMOTE/packages" "${COMMON[@]}" --header-upload "Cache-Control: public, max-age=300"
"$RCLONE" copyto "$SRC/catalog.json" "$REMOTE/catalog.json" "${COMMON[@]}" \
  --header-upload "Cache-Control: public, max-age=300" --header-upload "Content-Type: application/json"

if [ "$PRUNE" = 1 ]; then
  "$RCLONE" sync "$SRC" "$REMOTE" --checkers 16 "${DRY[@]}"
fi
echo "fertig: $REMOTE"
