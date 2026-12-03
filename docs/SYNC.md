# Konto und Synchronisation (Online-Funktion a), Stand 29.11.2026 (iCloud in der Dev-Fassung, Firebase-Sync aus)

Ziel (Falk): Fahrten, Profil und Trainingseinstellungen zwischen den eigenen Geräten abgleichen, iOS jetzt, Android
später. **Kostenlos, freiwillig, offline zuerst.** Die App funktioniert ohne Konto und ohne Netz vollständig; ohne
Anmeldung stellt sie keine einzige Anfrage an unseren Server (Ausnahme: der Streckenkatalog beim Laden einer Strecke,
docs/STRECKEN-SERVER.md). Rennen (Abo) und Forschung sind eigene Bausteine; hier liegen nur ihre Grundlagen.

## Keine Gesundheitsdaten in der Synchronisation (Falk 03.12.2026)

Apple App Review Guideline 5.1.3 verbietet persönliche Gesundheitsdaten in iCloud; Apple Health gleicht sie selbst ab.
Darum gehen nie zum Server: Puls je Probe, Pulszonen, RR-Abstände, Puls in Splits und Programmphasen, Pulsgurt,
Aktivenergie (aus dem Körpergewicht geschätzt) – `WorkoutRecord.withoutHealthData()` in `AppSyncStore.ride(id:)` –,
die Einstellungen `profile.maxHR`, `profile.restHR`, `profile.weightKg` (aus `SyncSettingsCatalog` entfernt) und im
Schwellenprofil Herzprofil und Gesundheitsfragen (`ThresholdProfile.encodedForSync`; beim Übernehmen behält jedes
Gerät seine eigenen, `merged(withRemote:)`). Fahrten anderer Geräte kommen ohne Puls an; die eigenen behalten ihn.
Einmalige Bereinigung ab Build 9: `ICloudSyncController.syncNow` löscht beim ersten Abgleich je Gerät die Zone
(`icloud.healthDataRemoved.v1`) und lädt danach alles ohne Gesundheitsdaten neu hoch. Tests:
`SyncHealthFilterTests`.

## iCloud (CloudKit), seit 29.11.2026 in der Dev-Fassung; Firebase vorerst aus

Entscheidung (Falk, 29.11.2026): Die kostenlose Synchronisation zwischen den eigenen Apple-Geräten läuft über die
**private CloudKit-Datenbank in der iCloud des Nutzers**. Zuerst nur in der Dev-Fassung (Target RowCoachDev,
`EDITION_FULL`). Die **Firebase-Synchronisation ist vorerst aus**; ihr Code bleibt für Android (unten ab „Datenmodell
(Firestore)“ beschrieben, gilt weiter, sobald `AppEdition.firebaseSyncEnabled` wieder `true` ist).

```
 SwiftData / UserDefaults ─ AppSyncStore ─ SyncEngine (Kit, unverändert) ─┬─ CloudKitSyncBackend ── iCloud, private DB,
                                                │                         │    Container iCloud.com.falkue.RowCoach, Zone „RowCoach“
                                                └─ CloudKitAuthProvider ──┘    (→ PlatformAccountAuthProvider im Kit)
```

iCloud ist **ein weiteres Ziel hinter derselben `SyncEngine`**: Merge, Konfliktregeln, Tombstones, Erststand, Stückelung
und „ohne Konto keine Anfrage“ sind dieselben wie oben. Nur Lesen und Schreiben ist CloudKit-spezifisch.

### Schalter und Fassungen

| Schalter (`AppEdition`) | Dev | Basis (Store) |
|---|---|---|
| `iCloudSyncEnabled` | an | aus, nur vorbereitet (Dateien in `Sync/` sind dort nicht kompiliert, kein iCloud-Entitlement, keine Netzanfrage) |
| `firebaseSyncEnabled` | **aus** (vorerst, Falk 29.11.2026; später für Android) | aus |
| `firebaseAccountEnabled` (Konto für Online-Rennen) | an | aus |

- Nutzerschalter „Mit iCloud synchronisieren“ (`icloud.enabled`, **Standard aus**), Einstellungen → Bereich
  „iCloud-Synchronisation“ (`ICloudSyncSection`). Er ersetzt den Eintrag „Konto & Synchronisation“.
- **Ohne Freigabe keine Anfrage:** Solange der Schalter aus ist, entsteht weder Engine noch `CKContainer`, und es gibt
  keine CloudKit-Anfrage, auch kein `accountStatus`. `PlatformAccountAuthProvider` (Kit) ruft die Kontoabfrage nur bei
  eingeschaltetem Schalter auf; `CloudKitSyncBackend` wirft ohne bekanntes Konto `notSignedIn`, bevor etwas hinausgeht.
  Tests: `CloudKitSyncLogicTests.testICloudOffMeansNoAccountQueryAndNoRequest` (Kontoabfragen und Serveranfragen
  bleiben 0, auch für `status()`, `rideCursor()`, Export, Löschen), `testNoICloudAccountMeansSignedOutWithoutRequest`.
- Einwilligungsdialog: keiner. Die Daten liegen in der eigenen iCloud, wir haben keinen Zugriff (Text im Bereich:
  „Nur du hast Zugriff, auch wir nicht.“). Die Firebase-Einwilligung (`consent/sync`) betrifft iCloud nicht.

### Konto

- Angemeldet ist, wer auf dem Gerät bei iCloud angemeldet ist (`CKContainer.accountStatus == .available`).
- uid = `"icloud"` + 32 Hex-Zeichen von SHA-256 über die Record-ID des Nutzers (`fetchUserRecordID`, je Container
  stabil). **Kein Name, keine E-Mail.** Der Abgleichsstand liegt wie bei Firebase je uid in
  `Application Support/Sync/<uid>.json`; ein Firebase-Abgleichsstand daneben bleibt unberührt.
- `CKAccountChanged` und jede Rückkehr in den Vordergrund verwerfen den zwischengespeicherten Schlüssel. Ein anderes
  iCloud-Konto ergibt eine andere uid und damit einen eigenen Abgleichsstand (wie beim Kontowechsel oben); die Fahrten
  des Geräts gehen dann auch in dieses Konto (Test `testICloudAccountSwitchStartsOwnLedger`).
- Ohne Netz gilt der zuletzt bekannte Schlüssel (`icloud.lastAccountKey`), damit lokale Änderungen schon gestempelt
  werden; `CKAccountChanged` löscht ihn.

### Record-Schema (Zone „RowCoach“ in der privaten Datenbank)

| Record-Typ | recordName | Felder |
|---|---|---|
| `Ride` | Fahrt-UUID (gross) | `schema` (Int, `SyncSchema.version`), `rideId`, `start` (Date), `distance`, `activeDuration` (Double), `recordJSON` (String, `WorkoutRecord` ohne Zeitreihe, ≤ 200 KB), `samples` (Bytes, `SampleCodec`) **oder** `samplesAsset` (CKAsset), `codec`, `thinned` (Int), `effortJSON`, `effortClock` (String, HLC), `deleted` (Int 0/1), `deletedClock` |
| `Settings` | `settings-profile`, `settings-program`, `settings-motivation` | `schema`, `doc`, `fields` (String: `SettingsDocument` als JSON, je Feld Wert + HLC) |
| `Consent` | `consent-sync`, `consent-research` | `schema`, `kind`, `granted` (0/1), `textVersion`, `locale`, `decidedAt` – heute nicht benutzt (Schnittstelle vollständig) |
| `ConsentLog` | `consentlog-<UUID>` | wie `Consent` |

- Die Feldnamen sind bewusst eigene (nicht `RideWire.Field`), damit keiner mit CloudKit-Systemfeldern kollidiert.
- **Grösse:** CloudKit erlaubt 1 MB je Record ohne Assets. Die Zeitreihe liegt als Bytes im Record, solange
  `recordJSON` + Zeitreihe + Belastung ≤ 800 KB sind (`CloudKitConfig.inlineRecordBudget`); sonst als ein CKAsset
  (die Firestore-Stücke aus `RideWireCodec` werden dafür aneinandergehängt). Eine Stunde Fahrt ≈ 40–50 KB, also fast
  immer im Record.
- Ein Tombstone behält nur `schema`, `rideId`, `deleted = 1`, `deletedClock`; alle Trainingsdaten werden entfernt.

### Ablauf

- **Holen:** `CKDatabase.recordZoneChanges` (entspricht `CKFetchRecordZoneChangesOperation`) mit gespeichertem Change
  Token. Die Engine fragt mit einem Zeit-Cursor (`fetchRides(since:)`); das `ChangeTokenBook` (Kit) legt nach jeder
  Seite den neuen Token unter einem neuen, streng wachsenden Cursor ab, den die Engine wie bisher speichert. Kennt das
  Backend einen Cursor nicht (Abgleichsstand nicht gespeichert, Absturz, Token verworfen), holt es alles von vorn –
  das kostet nur Zeit, Zusammenführen ist idempotent. Tokens je uid in `Application Support/Sync/<uid>.tokens.json`
  (nicht in UserDefaults, deren Änderungsmeldung würde einen Abgleich auslösen). Tests:
  `testChangeTokenBookCursorsAreUniqueAndBounded`, `testChangeTokensLoseNothingWhenLedgerIsLost`.
- **Senden:** `CKDatabase.modifyRecords` (entspricht `CKModifyRecordsOperation`), nicht atomar, immer mit
  `savePolicy = .ifServerRecordUnchanged`:
  - neue Fahrt: gibt es den Record schon (auch als Tombstone), meldet CloudKit `serverRecordChanged` → die vorhandene
    bleibt (Fahrten unveränderlich, Entdoppeln über die id);
  - Belastung und Tombstone: Record lesen, Regel anwenden (Belastung nur mit neuerem HLC, nie auf einem Tombstone;
    Tombstone endgültig), schreiben; bei `serverRecordChanged` neu lesen und die Regel erneut anwenden (höchstens 4
    Runden);
  - Einstellungen: Record lesen, `SyncMerge.mergeSettings` (je Feld neuerer Zeitstempel), nur bei unverändertem
    Server-Stand schreiben, sonst neu lesen – das ersetzt die Firestore-Transaktion.
- **Zone:** wird beim ersten Schreiben angelegt (`save(CKRecordZone)`); fehlt sie beim Holen und hatte dieses Gerät
  noch nie geholt, ist das Ergebnis einfach leer.
- **Auslöser** (`ICloudSyncController`): Start (wenn eingeschaltet), Rückkehr in den Vordergrund, 15 s nach einer
  gespeicherten Fahrt, 5 s nach einer geänderten Einstellung, „Jetzt abgleichen“, Einschalten, Kontowechsel.
  **Keine Live-Aktualisierung:** kein `CKDatabaseSubscription`, also keine Push-Berechtigung (`aps-environment`)
  nötig. Ein zweites Gerät sieht Änderungen beim nächsten Auslöser (z. B. wenn man es in die Hand nimmt).
- **„Daten in iCloud löschen“** (mit Rückfrage): löscht die Zone; die Daten auf dem Gerät bleiben, die
  Synchronisation geht aus (sonst lüde der nächste Abgleich alles wieder hoch). Ein anderes Gerät merkt beim nächsten
  Holen, dass die Zone fehlt, obwohl es schon abgeglichen hatte, verwirft seinen Abgleichsstand und schaltet die
  Synchronisation ebenfalls aus (Hinweis im Bereich). Dasselbe gilt, wenn man die Daten in den iOS-Einstellungen
  (iCloud → Speicher verwalten) löscht.

### Fehler

| CloudKit | `SyncError` | Anzeige |
|---|---|---|
| `networkUnavailable`, `networkFailure` | `network` | „Keine Verbindung“ – nächster Auslöser |
| `requestRateLimited`, `zoneBusy`, `serviceUnavailable` | `rateLimited(retryAfter:)` (aus `retryAfterSeconds`, sonst 30 s) | „Kurze Pause“, neuer Versuch nach `retryAfter` (5 s bis 1 h) |
| `quotaExceeded` | `quotaExceeded` | „iCloud-Speicher voll“ + Hinweis, Speicher freizugeben |
| `notAuthenticated`, `accountTemporarilyUnavailable`; `accountStatus` ≠ available | `notSignedIn` bzw. `signedOut` | „iCloud nicht angemeldet“ → „In den Einstellungen bei iCloud anmelden“; eingeschränkt / vorübergehend nicht verfügbar eigene Texte |
| `zoneNotFound`, `userDeletedZone` | Zone anlegen bzw. „anderswo gelöscht“ (oben) | |
| `serverRecordChanged` | intern: neu lesen, Regel erneut anwenden | |
| `changeTokenExpired` | intern: Token verwerfen, alles neu holen | |
| `limitExceeded` | intern: Anfrage halbieren | |
| `partialFailure` | erster Einzelfehler | |
| `incompatibleVersion`, neuere `schema` | `needsAppUpdate` | „Bitte RowCoach aktualisieren“ |

`SyncError` hat dafür seit 29.11.2026 zwei neue Fälle: `quotaExceeded`, `rateLimited(retryAfter:)` (Test
`testQuotaAndRateLimitArePassedThrough`).

### Firebase vorerst aus – was bleibt

- `AppEdition.firebaseSyncEnabled = false`: kein Abgleich, kein Schalter, keine Live-Aktualisierung, keine
  Forschungs-Einwilligung in der Oberfläche; die Engine des `SyncController` meldet immer `.disabled`.
- **Firebase startet beim App-Start nicht mehr**, auch nicht mit `sync.accountActive` von früher.
- **Online-Rennen brauchen weiter das Firebase-Konto** (Realtime Database und Firestore-Regeln verlangen eine
  bestätigte Anmeldung). Deshalb bleibt die Anmeldung, aber nur über „Rennen“: Hinweis „Für Online-Rennen anmelden“
  → „Anmelden“ bzw. Menü → „Konto für Online-Rennen“ (`AccountSyncView` ohne Synchronisation und Forschung, mit
  Abmelden, Export und Löschen früher synchronisierter Server-Daten, Konto löschen). Ein bestehendes Konto wird erst
  beim Öffnen der Rennen oder dieser Ansicht geladen (`SyncController.activateIfSignedIn`); erst dann richtet sich
  Firebase ein.
- Ein vorhandener Firebase-Abgleichsstand (`Sync/<uid>.json`, `sync.enabled`) und die Daten in Firestore bleiben
  unangetastet; wird `firebaseSyncEnabled` wieder `true`, geht es dort weiter.
- App Check: hängt nur an `FirebaseBootstrap`, also nur noch an Rennen.

### Am Mac und im Developer-Konto

1. `cd App && xcodegen generate`. RowCoachDev bekommt jetzt `RowCoach/RowCoachDev.entitlements` (HealthKit + iCloud:
   `com.apple.developer.icloud-services = [CloudKit]`, `com.apple.developer.icloud-container-identifiers =
   [iCloud.com.falkue.RowCoach]`); die Store-Fassung behält `RowCoach.entitlements` ohne iCloud.
2. **Container anlegen:** Xcode → Target RowCoachDev → Signing & Capabilities → iCloud: „CloudKit“ ist angehakt, der
   Container `iCloud.com.falkue.RowCoach` steht in der Liste; ist er rot, mit dem Pfeil/„+“ anlegen lassen. Alternativ
   im Portal (Certificates, Identifiers & Profiles → Identifiers → iCloud Containers → „+“), dann App-ID
   `com.falkue.RowCoach` → Capability iCloud (CloudKit) einschalten und den Container zuweisen. Danach
   `xcodebuild … -scheme RowCoachDev -allowProvisioningUpdates` (oder ein Build in Xcode) holt das neue Profil. Die
   App-ID ist dieselbe wie für die Store-Fassung; das ist unschädlich, deren Entitlements fragen kein iCloud an.
3. **Schema:** In der Development-Umgebung legt CloudKit Record-Typen und Felder beim ersten Speichern selbst an
   (Debug-Build vom Mac). Abfragen nutzt die App keine, also keine Indizes nötig. Zum Ansehen der Records in der
   CloudKit Console (icloud.developer.apple.com → Container → Development → Private Database → Zone „RowCoach“,
   „Act as iCloud Account“ mit der Test-Apple-ID) für `Ride` und `Settings` den Index `recordName` = Queryable anlegen.
4. **Vor TestFlight/Release: Schema auf Production** (CloudKit Console → Deploy Schema Changes…). TestFlight- und
   App-Store-Builds sprechen die Production-Umgebung an, dort entstehen keine Typen von selbst; ohne Deploy schlägt
   das erste Speichern fehl.
5. **Beim ersten Start prüfen:** Einstellungen → „iCloud-Synchronisation“: Schalter aus, Status „Aus“. Mit dem
   Network-Instrument bzw. dem Protokoll: keine Verbindung zu `*.icloud.com`/CloudKit, keine zu
   `firestore.googleapis.com`/`identitytoolkit.googleapis.com` (auch mit früherem Firebase-Konto), bis man den
   Schalter einschaltet bzw. die Rennen öffnet. Einschalten → „Läuft …“ → „Zuletzt abgeglichen um …“; in der Console
   erscheint die Zone „RowCoach“ mit `Ride`- und `Settings`-Records. Ohne iCloud-Anmeldung (Simulator frisch):
   „iCloud nicht angemeldet“ mit Hinweis.

### Testen mit zwei Geräten (gleiche Apple-ID)

1. Zwei Geräte (iPhone + iPad, oder zwei Simulatoren, in beiden in den Einstellungen bei iCloud mit derselben
   Test-Apple-ID angemeldet), Debug-Build RowCoachDev auf beiden. Für Simulatorfahrten `-syncSimulatedRides 1`.
2. Auf beiden „Mit iCloud synchronisieren“ einschalten. A: Fahrt speichern → nach ≈ 15 s hochgeladen. B in den
   Vordergrund holen oder „Jetzt abgleichen“ → Fahrt erscheint, ohne zweites Training in Apple Health.
3. A: Maximalpuls, Wochenziel, Figur ändern → nach ≈ 5 s hochgeladen; B in den Vordergrund → übernommen.
   Gleichzeitig auf A Maximalpuls und auf B Bestzeit ändern → beide Werte bleiben (feldweise).
4. Belastung einer Fahrt auf B ändern → A übernimmt. Fahrt auf A löschen → verschwindet auf B und kommt nie zurück.
5. Neues drittes Gerät (oder App neu installiert) mit Standardwerten → holt Fahrten und Profil, überschreibt nichts.
6. A offline (Flugmodus): Fahrt speichern → Status „Keine Verbindung“; wieder online, App in den Vordergrund → lädt.
7. „Daten in iCloud löschen“ auf A → Console leer, A behält alles, Schalter aus. B: nächster Abgleich → Hinweis
   „…auf einem anderen Gerät gelöscht“, Schalter aus, Daten bleiben.
8. Auf B in den iOS-Einstellungen bei iCloud abmelden → Status „iCloud nicht angemeldet“; mit anderer Apple-ID anmelden
   → eigener Abgleichsstand, die Fahrten von B gehen in dieses Konto, das erste bleibt unverändert.
9. Rennen: früheres Firebase-Konto → Tab Strecken → Rennen öffnet und lädt das Konto (erst jetzt Firebase-Verbindungen);
   ohne Konto „Für Online-Rennen anmelden“ → Kontoansicht ohne Synchronisationsschalter.

## Überblick

```
 SwiftData (Fahrten) ─┐                         ┌─ FirestoreSyncBackend ── Firestore europe-west6 (Zürich)
 UserDefaults (Einst.)┼─ AppSyncStore ─ SyncEngine (Kit) ─┤      users/{uid}/rides, settings, consent, …
 Sync/<uid>.json ─────┘   (SyncLocalStore)  │             └─ NoopSyncBackend (Standard, kein Netz)
                                            └─ AuthProvider: FirebaseAuthProvider | NoopAuthProvider
```

| Ort | Inhalt |
|---|---|
| `App/RowCoachKit/Sources/RowCoachKit/Sync/` | `HybridLogicalClock.swift` (Zeitstempel), `SampleCodec.swift` (Zeitreihe binär), `SyncModels.swift` (Serverform, Einstellungskatalog, Einwilligung, Berechtigung, Export), `SyncMerge.swift` (Konfliktregeln, Abgleichsstand `SyncLedger`), `SyncEngine.swift` (Ablauf), `SyncProviders.swift` (Schnittstellen + No-op + In-Memory), `PlatformAccount.swift` (iCloud: Plattform-Konto `PlatformAccountAuthProvider`, `ChangeTokenBook`) |
| `App/RowCoachKit/Tests/RowCoachKitTests/SyncTests.swift` | 35 Tests (Linux): Uhr, Binärform, Stückelung, Merge, Konflikte, Löschung, Idempotenz, Abbruch, „ohne Konto keine Anfrage“; iCloud-Logik (`CloudKitSyncLogicTests`: ohne Freigabe keine Kontoabfrage, Kontowechsel, Change Tokens) |
| `App/RowCoach/Sync/` | `FirebaseBootstrap` (Firebase erst bei Bedarf), `FirebaseAuthProvider`, `FirestoreSyncBackend`, `AppSyncStore`, `SyncController`, `AccountSyncView` (seit 29.11.2026: Konto für Online-Rennen, erreichbar über „Rennen“); iCloud: `CloudKitSyncBackend`, `CloudKitAuthProvider`, `ICloudSyncController`, `ICloudSyncSection` (Einstellungen → iCloud-Synchronisation) |
| `firebase/firestore.rules`, `firebase/firestore.indexes.json` | Sicherheitsregeln, Index-Ausnahmen für grosse Felder |
| `firebase/tests/` | Regeltests für den Emulator (siehe „Regeln testen“) |

Alles ausser Firebase-SDK und Oberfläche liegt im Kit (nur Foundation) und gilt damit auch für Android
(docs/ANDROID.md); Android braucht nur eine eigene `SyncBackend`/`AuthProvider`-Umsetzung über das Firebase-Android-SDK.

## Offline zuerst und „ohne Konto nichts“

- Die App liest und schreibt immer nur ihren lokalen Speicher (SwiftData, UserDefaults). Der Abgleich läuft daneben.
- `SyncEngine.sync()` prüft zuerst den Schalter „Synchronisation“ (Standard aus) und dann das Konto. Fehlt eins,
  endet sie mit `.disabled` bzw. `.signedOut`, **bevor** sie den Server anspricht. Dasselbe gilt für Einwilligung,
  Export und Löschen. Test: `SyncEngineTests.testNoAccountNoRequest` (Anfragezähler bleibt 0),
  `testSyncOffMeansNoRequestEvenWhenSignedIn`, `testUnverifiedEmailDoesNotPush`, `testOfflineDefaultEngine`.
- Firebase selbst wird erst eingerichtet (`FirebaseBootstrap.configureIfNeeded`), wenn jemand auf „Anmelden“,
  „Registrieren“ oder „Mit Google anmelden“ tippt, oder beim Start, wenn auf dem Gerät schon jemand angemeldet ist
  (`sync.accountActive`). Vorher lädt die App nur den Code des SDK, ruft es aber nicht auf.
- Abmelden lässt alle Daten auf dem Gerät. Meldet sich danach ein anderes Konto an, beginnt dessen Abgleich bei null
  (eigener Abgleichsstand je uid) und lädt die Fahrten des Geräts in dieses Konto.

## Datenmodell (Firestore)

```
users/{uid}                              (kein eigenes Dokument)
  rides/{rideId}                         eine Fahrt; rideId = WorkoutRecord.id (UUID, gross)
    chunks/{0…7}                         nur sehr lange Fahrten: Teile der Binärdaten
  settings/{profile|program|motivation}  Einstellungen, je Feld mit Zeitstempel
  consent/{research|sync}                aktueller Stand jeder Einwilligung
  consentLog/{autoId}                    Protokoll aller Entscheidungen (nur anhängen)
  entitlements/{races}                   Berechtigungen (nur der Server schreibt)
```

### Fahrten: unveränderlich, angehängt

| Feld | Inhalt |
|---|---|
| `v` | Schemaversion (`SyncSchema.version` = 1). Neuere Version auf dem Server → die App meldet „bitte aktualisieren“ statt falsch zu lesen. |
| `id`, `start`, `distance`, `activeDuration` | Kennung und Listenfelder (lesbar ohne die Binärdaten) |
| `record` | `WorkoutRecord` als JSON **ohne** Zeitreihe, RR und Belastung (Kopf, Zusammenfassung, Splits, Phasen); ≤ 200 KB |
| `samples` | Zeitreihe + RR binär (`SampleCodec`), wenn ≤ 700 KB; sonst fehlt das Feld und `chunks/` trägt die Teile |
| `codec`, `chunkCount`, `thinned` | Format der Binärdaten, Zahl der Teile, ggf. Ausdünnungsschritt |
| `effort`, `effortClock` | Belastung (`WorkoutEffort` als JSON) und ihr HLC-Zeitstempel – der einzige veränderliche Teil |
| `deleted`, `deletedClock` | Tombstone (siehe Löschungen) |
| `updatedAt` | Serverzeit (`request.time`), Grundlage der Abfrage „was hat sich seit … geändert“ |

- Eine Fahrt wird einmal angelegt und dann nie mehr verändert, nur die Belastung kann nachträglich wechseln (eigene
  Einschätzung nach der Fahrt). Entdoppelt wird über die id: legt ein zweites Gerät dieselbe Fahrt an, bleibt die erste.
- Nicht synchronisiert: Beispielfahrten (`-seedDemoHistory`) und Simulatorfahrten im Release-Build. Im Debug-Build
  gehen Simulatorfahrten mit (dort ist alles `rowcoach-dev`).
- Vom Server geholte Fahrten werden lokal als „in Apple Health gespeichert“ markiert (das andere Gerät hat sie
  geschrieben; Health gleicht selbst ab), damit kein zweites Health-Training entsteht.

### Grössenbudget

Firestore erlaubt 1 MiB je Dokument (inklusive Feldnamen). `SampleCodec` speichert jede Spalte (Zeit in ms, Distanz in
cm, Tempo in 0,01 s, Schlagzahl, Leistung, Puls) als Differenz zum Vorwert mit ZigZag-Varint; RR in ms ebenso.
Auflösung feiner als der PM5 liefert, also ohne Informationsverlust. Keine Kompressionsbibliothek nötig (auf
Linux/Android fehlt `NSData.compressed`).

| Fahrt | JSON (heute lokal) | Server |
|---|---|---|
| 1 h, 1 Hz, mit Puls und RR | ≈ 250 KB | ≈ 30–40 KB Binär + ≈ 5–10 KB `record` |
| 12 h (Marathon-Rekordversuch) | ≈ 3 MB | ≈ 0,4–0,5 MB, noch im Hauptdokument |
| 24 h mit stark schwankenden Werten | ≈ 6 MB | in `chunks/` (je ≤ 700 KB, höchstens 8) |

Erst wenn auch 8 Teile nicht reichen (≈ 5,6 MB Binär), dünnt `RideWireCodec` die Zeitreihe aus (jeder 2., 4., …
Punkt; ab Schritt 8 ohne RR) und vermerkt das in `thinned`. Test: `RideWireTests`.

### Einstellungen: feldweise, neuester Stand gewinnt

`settings/{doc}` = `{ v, fields: { <feld>: { v: <JSON-Text oder null>, c: <HLC> } }, updatedAt }`.

| Dokument | Felder (lokaler Schlüssel) |
|---|---|
| `profile` | `rower` (`profile.rower`: Anzeigename, Nationalität, Figur, Boot, Flaggen – **ohne Geschlecht**), `maxHR`, `restHR`, `best2k`, `weightKg`, `threshold` (`threshold.profile.v1`: Schwellenprofil, auf 15 000 Zeichen gekürzt, beim Übernehmen mit dem lokalen Verlauf vereinigt; docs/schwelle/UMSETZUNG.md) |
| `program` | `active` (`trainingProgram.active`, Zustand des Trainingsplans) |
| `motivation` | `weeklyGoal` (`home.weeklyGoal`), `successLines`, `milestones`, `goalKind`, `goalMinutes`, `goalSince`, `goalReviewDismissed`, `pauses`, `intention` |

Die Liste steht einmal im Kit (`SyncSettingsCatalog`) und in `firestore.rules` (Test prüft die Feldliste).
Gerätebezogenes bleibt lokal: gekoppelte Geräte, Erinnerungsprotokoll, Darstellung, Coach-Stimme, Strecken-Server.
Auch lokal bleiben der Schalter „Gewicht aus Apple Health übernehmen“ und der Stand des Gewichts (`profile.weightFromHealth`,
`profile.weightAsOf`, `profile.weightSeen`, `profile.weightHealthDate`). Ein aus Health übernommenes Gewicht geht als
normales `weightKg` mit. Die Regel gegen das Hin und Her steht in docs/HEALTH.md (Abschnitt Körpergewicht).
Fahrten tragen seit 28.11.2026 optional `summary.activeCalories` (aktive Energie, docs/KALORIEN.md). Das Feld ist
optional, ältere Geräte ignorieren es.
Ein entfernter Wert (z. B. Plan beendet) ist ein Feld mit `v: null` und eigenem Zeitstempel.

## Sync-Engine

Ablauf von `SyncEngine.sync()` (Kit, Actor, immer nur ein Lauf gleichzeitig):

1. Schalter und Konto prüfen (sonst Ende ohne Anfrage); E-Mail-Konto ohne Bestätigung → `.notVerified`.
2. **Lokal beobachten** (`SyncLedger.observe`): neue Fahrten merken, geänderte Belastung und gelöschte Fahrten mit
   HLC stempeln, geänderte Einstellungen stempeln. Der Abgleichsstand liegt je Konto in
   `Application Support/Sync/<uid>.json`; die SwiftData-Datenbank bleibt unverändert.
3. **Holen**: Fahrten mit `updatedAt` > letzter Cursor (Seiten à 100), zusammenführen, lokal anwenden (einfügen,
   Belastung ersetzen, löschen).
4. **Senden**: neue Fahrten, neuere Belastungen, Tombstones (je 20 pro Anfrage; Stand nach jedem Paket gesichert).
5. **Einstellungen**: holen, feldweise zusammenführen, lokal anwenden, eigene neuere Felder senden. Der Server führt in
   einer Transaktion noch einmal zusammen (gleiche Regel), die Regeln lehnen ältere Stände ab.

Auslöser in der App (`SyncController`): App wird aktiv, 15 s nach einer gespeicherten Fahrt, 5 s nach einer
geänderten Einstellung, „Jetzt abgleichen“, Einschalten, Anmelden und – solange die App im Vordergrund ist – eine
Änderung auf einem anderen Gerät (Live-Aktualisierung, unten). Lokale Änderungen werden 2 s nach dem Speichern gestempelt (`noteLocalChanges`, ohne Netz),
damit ein Konflikt nach dem Zeitpunkt der Änderung entschieden wird und nicht nach dem des nächsten Abgleichs.
Ein abgebrochener Abgleich (Netz weg) wiederholt beim nächsten Mal genau das Fehlende (Test
`testFailureMidwayRecoversWithoutDuplicates`).

### Live-Aktualisierung (Vordergrund)

Gewählt: **Firestore-Snapshot-Listener statt Abfrage alle 60 s** (27.11.2026).

- Solange die App im Vordergrund ist, angemeldet, schreibberechtigt und die Synchronisation an ist, lauscht
  `FirestoreSyncBackend.listenForRemoteChanges` auf `users/{uid}/settings` (die drei Dokumente) und auf
  `users/{uid}/rides` mit `updatedAt` > Cursor des letzten Abgleichs (Serverzeit, `SyncEngine.rideCursor()`; ohne
  Cursor die letzte Stunde – so verschluckt eine falsch gehende Geräteuhr nichts).
- Eine Meldung löst nur einen **normalen Abgleich** aus (2 s entprellt). Zusammengeführt wird weiter allein in der
  Engine (Kit); der Listener liest keine Daten aus.
- Übergangen werden: der erste Stand jedes Listeners (den holt der Abgleich beim Aktivwerden), Stände mit eigenen
  unbestätigten Schreibvorgängen und Meldungen während bzw. bis 3 s nach dem eigenen Abgleich (Echo der eigenen
  Schreibvorgänge). Eine echte Änderung genau in diesem Fenster kommt beim nächsten Auslöser.
- In den Hintergrund (`scenePhase == .background`): Listener weg, keine Verbindung. Ausschalten, Abmelden und „Alle
  Server-Daten löschen“ beenden ihn ebenfalls. Netzausfälle überbrückt das SDK selbst; bricht ein Listener mit
  Fehler ab (z. B. Regeln), neuer Versuch nach 1, 2, 4 … höchstens 15 min.
- **Kosten** (Firestore rechnet Listener wie Abfragen): je Wechsel in den Vordergrund ≈ 4 Lesevorgänge (3
  Einstellungsdokumente + mindestens 1 für die leere Fahrtenabfrage, zuzüglich Fahrten seit dem Cursor), danach 1
  Lesevorgang je geändertem Dokument plus der ausgelöste Abgleich (≈ 4–5). War das Gerät > 30 min offline, zählt das
  Wiederverbinden wie ein neuer Start. Bei typischer Nutzung (2 Geräte, je ≈ 3 × am Tag im Vordergrund, wenige
  Änderungen) ≈ 30–40 zusätzliche Lesevorgänge je Konto und Tag, ≈ 1000/Monat → ≈ 0,001 USD je Konto und Monat.
  Zum Vergleich die verworfene Abfrage alle 60 s: mindestens 4 Lesevorgänge je Minute im Vordergrund (Fahrten +
  3 Einstellungen), also ≈ 240 je Stunde – bei einer Stunde Nutzung am Tag ≈ 7000/Monat je Gerät, das 7- bis 20-Fache,
  und Änderungen kämen trotzdem bis zu 60 s später an.

### Konflikte

- **Uhr:** Hybrid Logical Clock je Gerät (`HybridTimestamp`: Wanduhr ms, Zähler, Geräte-Id). Streng wachsend, auch
  wenn die Geräteuhr zurückspringt; übernimmt beim Empfang den grössten bekannten Stand; Zeitstempel mehr als einen Tag
  in der Zukunft werden gekappt. Als Text lexikografisch sortierbar, damit die Regeln vergleichen können.
- **Fahrten:** angehängt, entdoppelt nach id (Inhalt unveränderlich).
- **Belastung:** neuester Zeitstempel gewinnt (Test `testEffortConflictLaterChangeWins`: B ändert später, gleicht
  aber zuerst ab – trotzdem gilt B auf allen Geräten).
- **Einstellungen:** je Feld neuester Zeitstempel (A ändert den Maximalpuls, B die Bestzeit → beides bleibt). Merge ist
  kommutativ, assoziativ und idempotent (Test).
- **Erstabgleich eines Geräts:** Werte, die schon vor der Anmeldung auf dem Gerät lagen, bekommen den „Erststand“
  (Wanduhr 0) und verlieren gegen den Server. So überschreibt ein neues iPad mit Standardwerten nicht das Profil vom
  iPhone; Werte, die der Server noch nicht kennt, gehen hinauf (Test `testNewDeviceWithDefaultsDoesNotOverwriteServer`).

### Löschungen (Tombstones)

- Löscht man eine Fahrt auf einem Gerät, ersetzt der Server sie durch einen Tombstone `{v, id, deleted: true,
  deletedClock, updatedAt}` – **ohne** Trainingsdaten (Datenschutz), Zusatzstücke werden im selben Batch gelöscht.
- Ein Tombstone gewinnt immer: die Fahrt verschwindet auf allen Geräten und kommt nie zurück, auch nicht, wenn ein
  anderes Gerät gleichzeitig die Belastung geändert hat oder die Fahrt erneut hochladen will (Regeln: keine Änderung
  an Tombstones). Test `testDeletionPropagatesAndNeverResurrects`.
- Wird eine Fahrt gelöscht, bevor sie je hochgeladen war, geht nichts hinaus (`testLocalDeleteBeforeUploadSendsNothing`).
- Tombstones bleiben liegen (wenige Byte). „Alle Server-Daten löschen“ entfernt auch sie.

## Schnittstellen (Kit)

| Protokoll | Zweck | Umsetzungen |
|---|---|---|
| `SyncBackend` | `fetchRides(since:)`, `push([RideChange])`, `fetchSettings`/`pushSettings`, `fetchConsents`/`pushConsent`, `exportAll`, `deleteAllUserData` | `NoopSyncBackend` (wirft `unavailable`), `InMemorySyncBackend` (Tests, gleiche Regeln wie Firestore), `FirestoreSyncBackend` (App) |
| `AuthProvider` | Konto: aktueller Nutzer, E-Mail anmelden/registrieren, Bestätigung, Passwort zurücksetzen, abmelden, Konto löschen | `NoopAuthProvider`, `InMemoryAuthProvider`, `FirebaseAuthProvider` (+ Google in der Hülle) |
| `EntitlementProvider` | Berechtigungen (Rennen-Abo, später) | `NoopEntitlementProvider` (immer inaktiv), `InMemoryEntitlementProvider` |
| `SyncLocalStore` | lokaler Speicher für die Engine | `InMemorySyncStore` (Tests), `AppSyncStore` (SwiftData/UserDefaults) |

`SyncEngine.offline(store:)` ist die Standardverdrahtung ohne Konto.

## Sicherheitsregeln (firebase/firestore.rules)

- Nur das eigene `users/{uid}`; kein Zugriff auf andere Konten, alles andere gesperrt.
- Schreiben nur mit bestätigter E-Mail oder über Google/Apple (`email_verified` bzw. Anmeldeanbieter).
- **Fahrten:** Anlegen nur mit gültiger Form (Feldliste, Typen, `id` = Dokument-Id im UUID-Format, `record` ≤ 200 KB,
  `samples` ≤ 700 KB oder Zusatzstücke, `updatedAt == request.time`, `deleted == false`). Ändern nur (a) Belastung mit
  neuerem HLC-Zeitstempel, sonst nichts, oder (b) Ersetzen durch einen gültigen Tombstone. Tombstones sind endgültig.
  Zusatzstücke nur im selben Batch wie die Fahrt (`getAfter`), Index < `chunkCount`, nicht änderbar.
- **Einstellungen:** nur die drei Dokumente, nur Felder aus dem Katalog, Wert Text ≤ 16 KB oder null, Zeitstempel im
  HLC-Format; kein Feld darf durch einen älteren Zeitstempel ersetzt werden.
- **Einwilligungen:** nur die Person selbst; Art `research` oder `sync`, `granted` bool, Textfassung, Sprache,
  Gerätezeit und **Serverzeit** (`at == request.time`). Das Protokoll ist nur anhängbar.
- **Berechtigungen:** lesen ja, schreiben nie (nur Admin SDK des Servers).
- Löschen der eigenen Dokumente ist erlaubt (Export/Löschen, Konto löschen).
- Index-Ausnahmen (`firestore.indexes.json`): `record`, `samples`, `effort`, Zeitstempel-Texte, `chunks.data`,
  `settings.fields` werden nicht indiziert (spart Speicher und Schreibkosten; abgefragt wird nur `updatedAt`).

### Regeln testen

Der Firestore-Emulator braucht **Java ≥ 21**; auf der Spark ist nur Java 8 – dort nicht installieren. Auf dem Mac
(oder einem Rechner mit Java 21):

```
brew install openjdk@21            # einmalig, falls nötig; JAVA_HOME setzen
npm install -g firebase-tools      # einmalig (oder npx firebase-tools)
cd firebase/tests && npm install
npm run emulator-test              # startet den Emulator (Port 8085, Projekt demo-rowcoach) und node --test
```

`firebase/tests/firestore.rules.test.mjs` prüft: Anlegen nur eigenes Konto/bestätigt/gültige Form, Lesen nur eigenes
Konto, Unveränderlichkeit, Belastung nur neuer, Tombstone endgültig, Zusatzstücke, Einstellungen (Feldliste, Form,
kein älterer Stand), Einwilligung mit Serverzeit, Berechtigungen nur Server, fremde Pfade gesperrt.
Das Projekt `demo-rowcoach` ist ein reines Emulator-Projekt (kein Zugriff auf rowcoach-dev/prod).

**Deploy erst nach Prüfung (Falk):** `firebase deploy --only firestore:rules,firestore:indexes -P dev`, nach Test auf
dem Gerät `-P prod`. Realtime-Database-Regeln und Rennen-Regeln in Firestore: docs/MULTIPLAYER.md „Umsetzung Firebase“
(auf rowcoach-dev deployt am 28.11.2026: `firebase deploy --only database,firestore:rules --project dev`).

## Anmeldung

- **E-Mail/Passwort:** Registrieren schickt sofort den Bestätigungslink; bis zur Bestätigung zeigt die App nur
  „Ich habe bestätigt“ / „Link erneut senden“ (die Regeln würden Schreibvorgänge ohnehin ablehnen). „Passwort
  vergessen?“ schickt die Firebase-Mail zum Zurücksetzen (Text ohne Hinweis, ob das Konto existiert).
  E-Mail-Vorlagen (Absender, Sprache de/en) in der Firebase-Konsole unter Authentication → Templates einstellen.
- **Google:** GoogleSignIn-SDK; braucht `CLIENT_ID`/`REVERSED_CLIENT_ID` in der GoogleService-Info.plist. Die heutigen
  plists (dev/prod) enthalten sie **noch nicht** → nach dem Einschalten von Google die plists neu aus der Konsole laden.
  Die Build-Phase trägt `REVERSED_CLIENT_ID` als URL-Schema in die gebaute Info.plist ein; ohne den Schlüssel ist der
  Knopf ausgegraut.
- **Sign in with Apple:** vor dem Store-Start nötig (App-Store-Richtlinie 4.8: wer Google-Anmeldung anbietet, muss eine
  gleichwertige datensparsame Anmeldung anbieten). Braucht die Berechtigung „Sign in with Apple“ im App-Profil,
  Anbieter „Apple“ in Firebase und `ASAuthorizationAppleIDProvider` + `OAuthProvider.appleCredential` in
  `FirebaseAuthProvider`. Noch nicht gebaut.
- **Konto löschen** in der App (Pflicht nach Richtlinie 5.1.1(v)): erst alle Server-Daten, dann das Firebase-Konto.
  Verlangt Firebase eine frische Anmeldung, meldet die App das.

## App Check

- Debug-Build ohne Startargument: **kein App Check**. Ohne gesetzte Factory nähme Firebase auf iOS von selbst
  DeviceCheck – im Simulator scheitert das bei jeder Anfrage („AppCheck failed“ im Protokoll). Deshalb setzt
  `FirebaseBootstrap` im Debug `NoAppCheckProviderFactory` (liefert keinen Anbieter → App Check wird nicht
  eingerichtet, kein Token, keine Anfrage an `firebaseappcheck.googleapis.com`). Solange die Durchsetzung aus ist,
  nimmt der Server die Anfragen an.
- Debug-Build mit `-appCheckDebug 1`: `AppCheckDebugProviderFactory` – das Debug-Token steht beim ersten Start im
  Xcode-Protokoll und wird in der Konsole (App Check → Apps → Debug-Tokens) eingetragen.
- Release: `DeviceCheckProviderFactory` (ohne zusätzliche Berechtigung). Besser später App Attest (braucht die
  Berechtigung `com.apple.developer.devicecheck.appattest-environment`).
- Durchsetzung (Enforcement) für Firestore und Authentication erst einschalten, wenn die Metriken in der Konsole nur
  noch gültige Anfragen zeigen.

## Datenschutz

- **Ort:** Firestore `(default)` in europe-west6 (Zürich) – Fahrten, Einstellungen, Einwilligungen liegen in der
  Schweiz. **Firebase Authentication** (E-Mail-Adresse, Google-Kennung) ist ein globaler Dienst von Google und
  verarbeitet auch in den USA (Grundlage: Google Cloud Data Processing Addendum mit Standardvertragsklauseln bzw.
  Swiss-U.S. Data Privacy Framework). Das steht im Einwilligungstext der Synchronisation. Die Realtime Database
  (europe-west1, Belgien) betrifft nur Rennen.
- **Gesundheitsdaten:** Puls und RR sind Gesundheitsdaten – DSGVO Art. 9 („besondere Kategorien“) bzw. nDSG Art. 5
  lit. c („besonders schützenswerte Personendaten“). Rechtsgrundlage der Synchronisation ist die **ausdrückliche
  Einwilligung** (Art. 9 Abs. 2 lit. a DSGVO; Art. 6 Abs. 7 nDSG): Einschalten nur über den Dialog mit dem Text
  `SyncSettings.syncConsentText`, gespeichert als `consent/sync` mit Textfassung (`sync-2026-11`), Sprache, Gerätezeit
  und Serverzeit, dazu ein Eintrag im `consentLog`. Ausschalten speichert `granted: false`; die Daten bleiben, bis man
  „Alle Server-Daten löschen“ wählt.
- **Forschung:** eigene, ausdrückliche, widerrufbare Einwilligung (`consent/research`, Fassung `research-2026-11`),
  **Standard aus**, nicht an die Synchronisation gekoppelt (eigener Schalter, eigener Text). Gespeichert mit Zeitpunkt
  und Textfassung, Widerruf ebenso (Protokoll bleibt bis zur Löschung). Auswertungen nur über Konten mit
  `granted == true` zum Zeitpunkt der Auswertung; veröffentlicht werden nur anonymisierte bzw. aggregierte Ergebnisse
  (keine Einzelfahrten, keine Anzeigenamen, Mindestgruppengrösse festlegen). Eine Auswertung ist **nicht** gebaut.
- **Datensparsamkeit:** kein Analytics, keine Werbe-Id, kein Geschlecht; der Anzeigename steckt nur im Profil.
  Gerätenamen von PM5/Pulsgurt stehen im `record` (wie lokal) – siehe offene Entscheidungen.
- **Auskunft und Übertragbarkeit (Art. 15/20 DSGVO, Art. 25/28 nDSG):** „Server-Daten exportieren“ erzeugt eine
  JSON-Datei mit allen Fahrten (vollständig, inkl. Zeitreihe), Einstellungen, Einwilligungen und Berechtigungen
  (`SyncExport`) und öffnet das Teilen-Menü.
- **Löschung (Art. 17):** „Alle Server-Daten löschen“ entfernt Fahrten, Zusatzstücke, Einstellungen, Einwilligungen und
  das Protokoll; das Gerät behält alles. „Konto löschen“ zusätzlich das Firebase-Konto. Berechtigungen (Abo) darf nur
  der Server löschen → beim Rennen-Abo eine Cloud Function `auth.user().onDelete` (oder die Erweiterung „Delete User
  Data“), die `users/{uid}` vollständig entfernt, auch was der Client nicht löschen darf. Backups: Firestore-PITR/Backups
  nur mit kurzer Aufbewahrung (≤ 7 Tage) einschalten und in der Datenschutzerklärung nennen.
- **Datenschutzerklärung und App-Store-Angaben** (App Privacy: Gesundheit & Fitness, Kontaktinfo E-Mail, nicht mit
  Tracking verknüpft) vor dem Store-Start anpassen.

## Kosten (grob)

Annahme „typische Nutzung“: 4 Fahrten/Woche (≈ 17/Monat) à 40 min, 2 Geräte, je Gerät ≈ 2 Abgleiche/Tag.

| Vorgang je Konto und Monat | Anzahl |
|---|---|
| Schreiben (Fahrten, Belastung, Einstellungen, Einwilligung) | ≈ 50 |
| Lesen (Abfrage je Abgleich ≥ 1, Einstellungen 3, Prüfen vor dem Anlegen, geholte Fahrten) | ≈ 500–600 |
| Lesen durch die Live-Aktualisierung (Listener im Vordergrund, oben) | ≈ 1000 |
| Speicher-Zuwachs (≈ 30 KB je Fahrt inkl. Index) | ≈ 0,5 MB/Monat, ≈ 6 MB nach einem Jahr |
| Download beim Einrichten eines neuen Geräts | einmal die ganze Historie (≈ 6 MB/Jahr Training) |

Kostenloser Rahmen von Firestore (Firebase-Dokumentation „Understand Cloud Firestore billing“, abgerufen 27.11.2026):
50 000 Lesevorgänge, 20 000 Schreib- und 20 000 Löschvorgänge pro Tag, 1 GiB Speicher, 10 GiB Datenübertragung pro
Monat. Damit reichen die Lesevorgänge für grob 900 aktive Konten am Tag (≈ 55 Lesevorgänge je Konto und Tag mit
Live-Aktualisierung, ohne sie ≈ 20 → 2500 Konten); zuerst wird der **Speicher** knapp
(1 GiB ≈ 170 Konten mit einem Jahr Historie).

Darüber (Blaze): Die Preise je Region stehen nur im Google-Cloud-Preisrechner; europe-west6 ist teurer als die
US-Regionen. Zur Abschätzung mit vorsichtigen Obergrenzen gerechnet (vor dem Start prüfen): 0,12 USD je 100 000
Lesevorgänge, 0,35 USD je 100 000 Schreibvorgänge, 0,30 USD je GiB und Monat. Ergibt je Konto und Monat:
Lesen ≈ 0,002 USD (mit Live-Aktualisierung), Schreiben ≈ 0,0002 USD, Speicher nach einem Jahr ≈ 0,002 USD – **zusammen weniger als 0,01 USD
je Konto und Monat**, 1000 Konten ≈ 2–3 USD/Monat, fast nur Speicher. Firebase Authentication (E-Mail, Google, Apple)
liegt bei diesen Zahlen im kostenlosen Rahmen. Die Synchronisation kann also dauerhaft gratis bleiben; ein Budget-Alarm
im Google-Cloud-Konto (z. B. 10 USD) gehört trotzdem dazu.

## Rennen-Abo (später, nur Platzhalter)

- Datenmodell: `users/{uid}/entitlements/races` = `{active, expiresAt, source (appStore|playStore|promo), productId,
  verifiedAt, originalTransactionId}`; im Kit `Entitlement`, `EntitlementStatus` (`isActive(at:)`).
- Kauf in der App über StoreKit 2 bzw. Play Billing; der Beleg geht an eine Cloud Function (App Store Server API /
  Google Play Developer API), die prüft und `entitlements/races` mit dem Admin SDK schreibt; App Store Server
  Notifications V2 / Real-time Developer Notifications halten den Stand aktuell. Die App liest nur
  (`EntitlementProvider`, heute `NoopEntitlementProvider` = immer inaktiv). Regeln: Clients dürfen dort nie schreiben.

## Auf dem Mac prüfen (stumm testen)

1. `cd App && xcodegen generate`, Xcode öffnen; Pakete (Firebase ≥ 12, GoogleSignIn ≥ 8) auflösen lassen.
2. **Ohne plist:** `App/Firebase/dev` kurz umbenennen → Build läuft (Warnung „fehlt – App ohne Konto“), App startet,
   Einstellungen → Konto & Synchronisation zeigt „kein Server eingerichtet“. Zurückbenennen.
3. **Ohne Anmeldung kein Netz:** App frisch installieren, normal benutzen (Fahrt mit Simulator, Einstellungen ändern),
   dabei im Xcode-Protokoll bzw. mit dem Network-Instrument prüfen: keine Verbindung zu `firestore.googleapis.com`,
   `identitytoolkit.googleapis.com`, `firebaseappcheck.googleapis.com`.
4. Regeln (nach Prüfung) nach `rowcoach-dev` deployen, App-Check-Debug-Token aus dem Protokoll in der Konsole eintragen.
5. Registrieren mit E-Mail → Bestätigungsmail → „Ich habe bestätigt“ → Synchronisation einschalten (Dialog) →
   Fahrten erscheinen in der Konsole unter `users/{uid}/rides`. „Passwort vergessen?“ testen.
6. Zweites Gerät (iPad + iPhone oder Simulator): anmelden, einschalten → Fahrten, Profil/Figur, Plan, Wochenziel kommen
   an; Belastung auf einem Gerät ändern → anderes Gerät; Fahrt löschen → verschwindet auf beiden.
7. Forschung an/aus → `consent/research` + `consentLog` in der Konsole; Export teilen (JSON ansehen); „Alle
   Server-Daten löschen“ → Konsole leer, Gerät unverändert; „Konto löschen“.
8. Google erst nach neuen plists (mit `CLIENT_ID`/`REVERSED_CLIENT_ID`).
9. **Live-Aktualisierung:** zwei Geräte angemeldet, beide im Vordergrund; auf A Wochenziel oder Maximalpuls ändern →
   B zeigt es nach ≈ 5–10 s ohne Neustart (Protokoll Kategorie Sync: „Live-Abgleich: … Änderung(en) in settings“).
   Fahrt auf A speichern → erscheint auf B. B in den Hintergrund und zurück: keine Fehlermeldung, Listener neu.
10. **App Check im Simulator (Debug, ohne `-appCheckDebug`):** kein „AppCheck failed“ mehr im Protokoll, keine
    Verbindung zu `firebaseappcheck.googleapis.com`; mit `-appCheckDebug 1` erscheint das Debug-Token wie bisher.
