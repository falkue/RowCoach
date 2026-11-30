# Strecken vom Server (Stand 28.11.2026: Cloudflare R2 unter courses.rowcoach.uk)

Ziel (Falk, 26.11.): Nicht alle Strecken mit der App ausliefern. Standard sind **Rhein Basel** (`rhein-basel`) und
**Spree Berlin-Mitte** (`berlin-spree-mitte`), festgelegt in `courses/bundled.json`. Alle anderen Strecken erscheinen in
der Auswahl ausgegraut. Ein Tippen lädt sie, danach sind sie auch offline fahrbar. Ein Turnier verlangt seine Strecke:
Bei der Anmeldung fordert die App zum Laden auf, ohne Strecke ist keine Teilnahme möglich.

## Aufbau
- **Server**: nur statische Dateien (später Firebase Hosting oder Cloud Storage, auch signierte URLs möglich):
  - `catalog.json`: Katalog aller Strecken (Titel, Region, Land, Stadt, Form, Länge, Grösse je Stufe, Version,
    `bundled`, `min_app_version`, Vorschaubild).
  - `packages/<id>/manifest-<stufe>.json`: Dateien der Strecke relativ zu `Courses/` mit Grösse und SHA-256.
  - `files/<pfad>`: die Dateien. Geteilte Szenen (z. B. Utoquai und Mythenquai) liegen nur einmal.
  - Erzeugt von `tools/coursebuilder/publish_catalog.py` nach `dist/courses/` (Hardlinks, kein Platzbedarf).
- **Kit** (RowCoachKit, portabel für Android):
  - `CourseCatalog.swift`: Katalog, Manifest, `CourseAvailability` (mitgeliefert / geladen / Update / nicht geladen /
    App zu alt), `CourseRequirement.check` (Start und Turnier-Anmeldung, optional Mindestfassung), Download-Planer.
  - `CourseInstaller.swift`: `CoursePackageSource` (HTTP, „kein Server“), `CourseInstaller` (lädt nur fehlende Dateien,
    prüft Grösse und SHA-256, schreibt `installed.json` erst am Schluss, entfernt nur nicht geteilte Dateien).
- **App**:
  - `CourseLibrary` liest Bundle und `Application Support/Courses` und kennt den Katalog (`catalogOnly`,
    `availability`, `readiness`).
  - `CourseDownloads` lädt Katalog und Strecken (Server-Adresse in den Entwicklereinstellungen,
    `courseServerURL`).
  - Strecken-Tab: ausgegraute Kacheln mit „Laden · 62 MB“, Fortschritt, Fehlertext.
- **Auslieferung**:
  - `install_courses.py --bundled-only` packt nur die Standardstrecken und den Katalog ins Bundle.
  - Solange es keinen Server gibt, liefert der Entwicklungs-Build weiter alle Strecken aus (`install_courses.py` ohne
    Option).

## Firebase später
- Hosting: `dist/courses/` deployen (`firebase deploy --only hosting`), Cache-Header für `files/` lang, für
  `catalog.json` kurz.
- Oder Storage plus Cloud Function für signierte URLs, falls Strecken einmal nur angemeldeten Nutzern gehören sollen.
- Die App braucht dafür nur eine andere `CoursePackageSource`.
- Turniere (docs/MULTIPLAYER.md) führen `courseId` und optional `courseVersion`. Die Anmeldung prüft
  `CourseLibrary.readiness(courseId:requiredVersion:)`.

## Lizenzen
Die Geodaten der Strecken stehen unter offenen Lizenzen mit Namensnennung (course.json `attribution`). Bevor Strecken
öffentlich auf einem Server liegen, die Bedingungen je Quelle prüfen (Weitergabe der abgeleiteten Szenen). Das
entscheidet Falk.

## Cloudflare R2 (seit 28.11.2026, Falk)
Grund: Firebase Hosting kostet im Blaze-Tarif rund 0,15 $ je GB Download (Spark gratis nur ca. 360 MB/Tag); ein Nutzer,
der alle Strecken lädt, zieht 4–5 GB. R2 berechnet keinen Download, nur Speicher (ca. 0,015 $/GB und Monat, 10 GB frei).
- Bucket `rowcoach-courses` in Falks Cloudflare-Konto, öffentlich nur über die eigene Domain https://courses.rowcoach.uk
  (r2.dev-Adresse aus). Eingerichtet über die QNAP-Session (Cloudflare-Änderungen nur mit Falks Ja).
- Zugang zum Hochladen: rclone-Remote `r2-rowcoach` in `~/.config/rclone/rclone.conf` auf der Spark (chmod 600; Token
  „rowcoach-courses-upload“, nur Object Read & Write auf diesen Bucket). Nie ins Repo.
- Veröffentlichen: `cd tools/coursebuilder && python3 publish_catalog.py`, dann `tools/coursebuilder/upload_r2.sh`
  (lädt Neues, Katalog zuletzt; `--prune` löscht Verwaistes; `--dry-run`). Cache-Control: Dateien/Vorschauen 1 Tag,
  Katalog/Manifeste 5 min.
- App: `CourseDownloads.defaultServer` = https://courses.rowcoach.uk (volle Fassung, Debug und Release); Basis-Fassung
  lädt nichts. Entwicklereinstellungen (`courseServerURL`) überschreiben die Adresse, z. B. zurück auf Firebase.
- Ein späteres bezahltes Strecken-Paket liesse sich mit zeitlich begrenzten Links (Worker + signierte URLs) schützen.

## Staging auf Firebase (26.–28.11.2026, abgelöst durch R2)
- Firebase Hosting im Projekt `rowcoach-dev`: https://rowcoach-dev.web.app/catalog.json (öffentlich, kein Konto).
- Testversionen der App (DEBUG) laden standardmässig von dort (`CourseDownloads.defaultServer`); die Store-Version
  zeigt erst auf `rowcoach-prod`, wenn dort Hosting (Blaze-Tarif) eingerichtet ist. Entwicklereinstellungen
  überschreiben die Adresse.
- Veröffentlichen: `cd tools/coursebuilder && python3 publish_catalog.py` → `dist/courses/`, dann
  `firebase deploy --only hosting --project dev`. Cache: Katalog und Manifeste 5 min, Dateien und Vorschauen 1 Tag.
- Nicht veröffentlicht: `courses/unpublished.json` (Japan bis zur GSI-Genehmigung, docs/LIZENZEN-GEODATEN.md).
- Quellenangaben nach der Lizenzprüfung: `tools/coursebuilder/fix_attribution.py`.
- Spark-Tarif: 10 GB Speicher, ca. 360 MB Übertragung pro Tag – genug zum Testen, nicht für Nutzer.
- Zum Testen des Ladens: App mit `install_courses.py --bundled-only` bauen (nur die zwei Standardstrecken im Bundle).

## Speicher im Spark-Tarif (28.11.2026)
Hosting speichert jede Fassung; im kostenlosen Tarif sind 10 GB Gesamtspeicher frei. Mit 50 Strecken in zwei Stufen
ist eine Fassung ~3–4 GB gross. Deshalb `maxVersions = 2` gesetzt (Site-Config über die Hosting-REST-API,
`PATCH sites/rowcoach-dev/config?updateMask=maxVersions`); ältere Fassungen werden automatisch gelöscht. Bei HTTP 429
„Hosting storage quota“ alte Fassungen löschen (`DELETE …/versions/<id>`, nie die aktuelle) oder auf Blaze wechseln.

## Neue und entfernte Strecken (30.11.2026, Falk)
- Die App holt `catalog.json` beim Öffnen der Streckenauswahl (offline still der letzte Stand).
- Der zuletzt geladene Server-Katalog gilt immer; der mitgelieferte nur, solange noch nie geladen wurde (vorher: der
  neuere von beiden – nach einem App-Update konnte eine entfernte Strecke kurz wieder als ladbar erscheinen).
- Neue Strecke im Katalog → ausgegraute Kachel, ladbar. Entfernt und nicht geladen → verschwindet. Entfernt, aber
  geladen → bleibt (installed.json, unabhängig vom Katalog) und ist fahrbar, bis der Nutzer sie entfernt; danach nicht
  wieder ladbar.
- Entfernen auf dem Server: Strecke in `courses/unpublished.json` (oder Ordner weg), `publish_catalog.py`, dann
  `upload_r2.sh --prune`.

## Vorschaubilder neuer Strecken (30.11.2026)
Die App bringt Vorschaubilder nur für Strecken mit, die beim Build im Katalog standen (`App/Courses/_previews`).
Für später auf den Server gekommene Strecken lädt `CourseDownloads.fetchMissingPreviews` nach jedem Katalogabruf die
fehlenden `previews/<id>.jpg` nach Application Support (`previews/`); Bilder von Strecken, die nicht mehr im Katalog
stehen, werden dort gelöscht. Vorher blieb die Kachel solcher Strecken leer (Build 8).
