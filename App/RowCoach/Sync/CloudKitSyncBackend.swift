import Foundation
import CloudKit
import os
import RowCoachKit

private let ckLog = Logger(subsystem: "com.falkue.RowCoach", category: "Sync")

/// Feste Angaben der iCloud-Synchronisation (docs/SYNC.md „iCloud (CloudKit)“)
enum CloudKitConfig {
    /// Container der Privatdatenbank. Beide Fassungen haben heute dieselbe Bundle-ID com.falkue.RowCoach
    /// (project.yml); der Container heisst danach, damit eine spätere Store-Fassung mit iCloud dieselben Daten sieht.
    /// Steht auch in project.yml (Entitlements des Targets RowCoachDev).
    static let containerIdentifier = "iCloud.com.falkue.RowCoach"
    /// Eigene Zone in der Privatdatenbank (Änderungen holen mit Change Token geht nur in eigenen Zonen)
    static let zoneName = "RowCoach"
    static let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
    /// Bytes im Record (Fahrtdaten + Zeitreihe + Belastung), bis zu denen die Zeitreihe als Bytes im Record liegt;
    /// darüber als CKAsset. CloudKit erlaubt 1 MB je Record ohne Assets.
    static let inlineRecordBudget = 800_000

    /// Container erst bei Bedarf erzeugen: ohne iCloud-Entitlement stürzt `CKContainer(identifier:)` ab, und vor der
    /// Freigabe („Mit iCloud synchronisieren“) soll ohnehin nichts mit CloudKit geschehen.
    static func container() -> CKContainer { CKContainer(identifier: containerIdentifier) }

    enum RecordType {
        static let ride = "Ride", settings = "Settings", consent = "Consent", consentLog = "ConsentLog"
    }

    /// Feldnamen (eigene Namen statt `RideWire.Field`, damit kein Name mit CloudKit-Systemfeldern kollidiert)
    enum Key {
        static let schema = "schema", rideId = "rideId", start = "start", distance = "distance"
        static let activeDuration = "activeDuration", recordJSON = "recordJSON", samples = "samples"
        static let samplesAsset = "samplesAsset", codec = "codec", thinned = "thinned", effortJSON = "effortJSON"
        static let effortClock = "effortClock", deleted = "deleted", deletedClock = "deletedClock"
        static let doc = "doc", fields = "fields"
        static let kind = "kind", granted = "granted", textVersion = "textVersion", locale = "locale"
        static let decidedAt = "decidedAt"
        /// Inhalt einer Fahrt; ein Tombstone hat davon nichts (Datenschutz, wie in Firestore)
        static let rideContent = [start, distance, activeDuration, recordJSON, samples, samplesAsset, codec, thinned,
                                  effortJSON, effortClock]
    }
}

/// `SyncBackend` über die private CloudKit-Datenbank des Nutzers (Container `CloudKitConfig.containerIdentifier`,
/// Zone „RowCoach“). Dieselbe `SyncEngine` und dieselben Regeln wie bei Firestore; zusammengeführt wird in der Engine
/// (`SyncMerge`), hier nur gelesen und geschrieben:
/// - Fahrten holen über die Änderungen der Zone mit Change Token. Die Engine fragt mit einem Zeit-Cursor; das
///   `ChangeTokenBook` (Kit) ordnet jedem zurückgegebenen Cursor den Token zu. Unbekannter Cursor → alles neu holen.
/// - Schreiben immer mit `savePolicy = .ifServerRecordUnchanged`: neue Fahrt anlegen (gibt es sie schon, bleibt sie),
///   Belastung nur mit neuerem Zeitstempel, Tombstone endgültig, Einstellungen feldweise zusammengeführt; bei
///   `serverRecordChanged` neu lesen und die Regel noch einmal anwenden.
/// - Ohne Konto (Provider ohne zwischengespeicherten Schlüssel) wirft jede Methode `notSignedIn`, bevor etwas
///   hinausgeht; der Container wird erst beim ersten echten Zugriff erzeugt.
final class CloudKitSyncBackend: SyncBackend {
    private let auth: CloudKitAuthProvider
    private var cachedDatabase: CKDatabase?
    private var zoneReady = false
    /// gesetzt, wenn die Zone verschwunden ist, nachdem dieses Gerät schon abgeglichen hatte (auf einem anderen
    /// Gerät „Daten in iCloud löschen“ oder in den iOS-Einstellungen gelöscht)
    private var zoneDeletedRemotely = false

    init(auth: CloudKitAuthProvider) {
        self.auth = auth
    }

    /// Fragt ab und setzt zurück, ob die Zone anderswo gelöscht wurde
    func consumeZoneDeleted() -> Bool {
        defer { zoneDeletedRemotely = false }
        return zoneDeletedRemotely
    }

    private func accountKey() throws -> String {
        guard let key = auth.cachedAccountKey else { throw SyncError.notSignedIn }
        return key
    }

    private func database() throws -> CKDatabase {
        _ = try accountKey()
        if let cachedDatabase { return cachedDatabase }
        let db = CloudKitConfig.container().privateCloudDatabase
        cachedDatabase = db
        return db
    }

    /// Kontowechsel: Zone neu prüfen
    func accountChanged() {
        zoneReady = false
    }

    // MARK: Fehler

    private func wrap<T>(_ work: () async throws -> T) async throws -> T {
        do {
            return try await work()
        } catch let e as SyncError {
            throw e
        } catch {
            ckLog.error("iCloud: \(String(describing: error), privacy: .public)")
            throw Self.map(error)
        }
    }

    static func map(_ error: Error) -> SyncError {
        if let e = error as? SyncError { return e }
        guard let ck = error as? CKError else { return .server(error.localizedDescription) }
        switch ck.code {
        case .networkUnavailable, .networkFailure:
            return .network(ck.localizedDescription)
        case .requestRateLimited, .zoneBusy, .serviceUnavailable:
            return .rateLimited(retryAfter: ck.retryAfterSeconds ?? 30)
        case .quotaExceeded:
            return .quotaExceeded
        case .notAuthenticated, .accountTemporarilyUnavailable:
            return .notSignedIn
        case .incompatibleVersion:
            return .needsAppUpdate
        case .partialFailure:
            if let first = ck.partialErrorsByItemID?.values.first { return map(first) }
            return .server(ck.localizedDescription)
        default:
            return .server(ck.localizedDescription)
        }
    }

    static func code(_ error: Error) -> CKError.Code? { (error as? CKError)?.code }

    static func isZoneMissing(_ error: Error) -> Bool {
        guard let ck = error as? CKError else { return false }
        if ck.code == .zoneNotFound || ck.code == .userDeletedZone { return true }
        if ck.code == .partialFailure, let errors = ck.partialErrorsByItemID?.values {
            return errors.contains { isZoneMissing($0) }
        }
        return false
    }

    static func isConflict(_ error: Error) -> Bool { code(error) == .serverRecordChanged }
    static func isUnknownItem(_ error: Error) -> Bool { code(error) == .unknownItem }

    // MARK: Zone und Speichern

    private func ensureZone(_ db: CKDatabase) async throws {
        guard !zoneReady else { return }
        _ = try await db.save(CKRecordZone(zoneID: CloudKitConfig.zoneID))
        zoneReady = true
    }

    /// Speichern ohne Atomarität; liefert die Fehler je Record. Zu grosse Anfragen (`limitExceeded`) werden halbiert.
    private func save(_ records: [CKRecord], _ db: CKDatabase,
                      policy: CKModifyRecordsOperation.RecordSavePolicy = .ifServerRecordUnchanged) async throws
        -> [CKRecord.ID: Error] {
        guard !records.isEmpty else { return [:] }
        do {
            let (results, _) = try await db.modifyRecords(saving: records, deleting: [], savePolicy: policy,
                                                          atomically: false)
            var failures = [CKRecord.ID: Error]()
            for (id, result) in results {
                if case .failure(let e) = result { failures[id] = e }
            }
            if failures.values.contains(where: { Self.isZoneMissing($0) }) { zoneReady = false }
            return failures
        } catch let e as CKError where e.code == .limitExceeded && records.count > 1 {
            let mid = records.count / 2
            var failures = try await save(Array(records[..<mid]), db, policy: policy)
            let rest = try await save(Array(records[mid...]), db, policy: policy)
            failures.merge(rest) { $1 }
            return failures
        }
    }

    // MARK: Fahrten

    static func rideID(_ id: String) -> CKRecord.ID { CKRecord.ID(recordName: id, zoneID: CloudKitConfig.zoneID) }

    func fetchRides(since cursor: Date?, limit: Int) async throws -> RidePage {
        let db = try database()
        let uid = try accountKey()
        return try await wrap {
            var book = ChangeTokenStore.load(uid: uid)
            var token = book.token(for: cursor).flatMap(ChangeTokenStore.unarchive)
            var rides = [SyncRide]()
            var more = false
            var expiredResets = 0
            while true {
                let fetched: ZonePage?
                do {
                    fetched = try await Self.zoneChanges(db, since: token, limit: limit)
                } catch let e as CKError where e.code == .changeTokenExpired && expiredResets == 0 {
                    expiredResets += 1
                    book.reset()
                    token = nil
                    continue
                }
                if let page = fetched {
                    for record in page.records where record.recordType == CloudKitConfig.RecordType.ride {
                        do {
                            rides.append(try RideWireCodec.decode(try Self.wire(from: record)))
                        } catch RideWireCodec.WireError.newerSchema {
                            throw SyncError.needsAppUpdate
                        } catch {
                            // eine beschädigte Fahrt soll den Abgleich der übrigen nicht aufhalten
                            ckLog.error("Fahrt \(record.recordID.recordName, privacy: .public) unlesbar: \(String(describing: error), privacy: .public)")
                        }
                    }
                    token = page.token
                    more = page.more
                    // Seiten nur mit Einstellungen übergehen, damit die Engine nicht vorzeitig aufhört
                    if !rides.isEmpty || !more { break }
                } else {
                    zoneReady = false
                    book.reset()
                    ChangeTokenStore.save(book, uid: uid)
                    if cursor != nil {
                        // Zone gab es schon (dieses Gerät hatte abgeglichen): anderswo gelöscht
                        zoneDeletedRemotely = true
                        throw SyncError.server(String(localized: "Die Daten in iCloud wurden gelöscht."))
                    }
                    return RidePage(rides: [], cursor: nil, hasMore: false)
                }
            }
            guard let token, let data = ChangeTokenStore.archive(token) else {
                return RidePage(rides: rides, cursor: cursor, hasMore: false)
            }
            let next = book.record(data, previous: cursor, now: Date())
            ChangeTokenStore.save(book, uid: uid)
            return RidePage(rides: rides, cursor: next, hasMore: more)
        }
    }

    static func number(_ value: Any?) -> NSNumber? { value as? NSNumber }

    static func wire(from r: CKRecord) throws -> RideWire {
        typealias K = CloudKitConfig.Key
        var blob = r[K.samples] as? Data
        if blob == nil, let asset = r[K.samplesAsset] as? CKAsset, let url = asset.fileURL {
            blob = try Data(contentsOf: url)
        }
        return RideWire(schemaVersion: number(r[K.schema])?.intValue ?? 1,
                        id: r.recordID.recordName,
                        startDate: r[K.start] as? Date,
                        distance: number(r[K.distance])?.doubleValue,
                        activeDuration: number(r[K.activeDuration])?.doubleValue,
                        recordJSON: r[K.recordJSON] as? String,
                        blob: blob,
                        codec: number(r[K.codec])?.intValue,
                        thinned: number(r[K.thinned])?.intValue,
                        effortJSON: r[K.effortJSON] as? String,
                        effortClock: r[K.effortClock] as? String,
                        deleted: (number(r[K.deleted])?.intValue ?? 0) != 0,
                        deletedClock: r[K.deletedClock] as? String)
    }

    static func isDeleted(_ r: CKRecord) -> Bool { (number(r[CloudKitConfig.Key.deleted])?.intValue ?? 0) != 0 }

    /// Serverform → Record (neu oder in einen gelesenen hinein). Liefert die temporäre Datei eines CKAsset, die nach
    /// dem Speichern gelöscht wird.
    static func rideRecord(_ wire: RideWire, into existing: CKRecord? = nil) throws -> (CKRecord, URL?) {
        typealias K = CloudKitConfig.Key
        let r = existing ?? CKRecord(recordType: CloudKitConfig.RecordType.ride, recordID: rideID(wire.id))
        r[K.schema] = wire.schemaVersion
        r[K.rideId] = wire.id
        if wire.deleted {
            for key in K.rideContent { r[key] = nil }
            r[K.deleted] = 1
            r[K.deletedClock] = wire.deletedClock
            return (r, nil)
        }
        r[K.deleted] = 0
        r[K.deletedClock] = nil
        r[K.start] = wire.startDate
        r[K.distance] = wire.distance
        r[K.activeDuration] = wire.activeDuration
        r[K.recordJSON] = wire.recordJSON
        r[K.codec] = wire.codec
        r[K.thinned] = wire.thinned
        r[K.effortJSON] = wire.effortJSON
        r[K.effortClock] = wire.effortClock
        let blob = wire.blob ?? wire.chunks.reduce(into: Data()) { $0.append($1) }
        let inlineBytes = (wire.recordJSON?.utf8.count ?? 0) + blob.count + (wire.effortJSON?.utf8.count ?? 0)
        r[K.samples] = nil
        r[K.samplesAsset] = nil
        guard !blob.isEmpty else { return (r, nil) }
        if inlineBytes <= CloudKitConfig.inlineRecordBudget {
            r[K.samples] = blob
            return (r, nil)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("rowcoach-ck-\(UUID().uuidString).bin")
        try blob.write(to: url, options: .atomic)
        r[K.samplesAsset] = CKAsset(fileURL: url)
        return (r, url)
    }

    /// Regel wie firestore.rules: Belastung nur mit neuerem Zeitstempel und nie auf einem Tombstone; ein Tombstone
    /// ersetzt die Fahrt endgültig. nil = nichts zu schreiben.
    static func apply(_ change: RideChange, to existing: CKRecord?) throws -> CKRecord? {
        switch change {
        case .create:
            return nil
        case .effort(_, let effort, let clock):
            guard let rec = existing, !isDeleted(rec) else { return nil }
            if let s = rec[CloudKitConfig.Key.effortClock] as? String, let old = HybridTimestamp(encoded: s), old >= clock {
                return nil
            }
            rec[CloudKitConfig.Key.effortJSON] = RideWireCodec.effortJSON(effort)
            rec[CloudKitConfig.Key.effortClock] = clock.encoded
            return rec
        case .tombstone(let id, let clock):
            if let rec = existing, isDeleted(rec) { return nil }
            let wire = RideWire(id: id.uuidString, deleted: true, deletedClock: clock.encoded)
            return try rideRecord(wire, into: existing).0
        }
    }

    func push(_ changes: [RideChange]) async throws {
        let db = try database()
        try await wrap {
            try await ensureZone(db)
            var files = [URL]()
            defer { for f in files { try? FileManager.default.removeItem(at: f) } }
            // Neue Fahrten anlegen; gibt es eine schon (auch als Tombstone), bleibt sie (serverRecordChanged)
            var creates = [CKRecord]()
            for case .create(let ride) in changes {
                let (rec, file) = try Self.rideRecord(try RideWireCodec.encode(ride))
                creates.append(rec)
                if let file { files.append(file) }
            }
            let createFailures = try await save(creates, db)
            for (_, e) in createFailures where !Self.isConflict(e) { throw Self.map(e) }
            // Belastung und Löschung: Server-Stand lesen, Regel anwenden, nur bei unverändertem Stand schreiben
            var pending = changes.filter { if case .create = $0 { return false } else { return true } }
            var round = 0
            while !pending.isEmpty {
                round += 1
                guard round <= 4 else { throw SyncError.server(String(localized: "iCloud: Änderung kollidiert wiederholt.")) }
                let fetched = try await db.records(for: pending.map { Self.rideID($0.rideId.uuidString) })
                var toSave = [CKRecord]()
                var changeOf = [CKRecord.ID: RideChange]()
                for change in pending {
                    let id = Self.rideID(change.rideId.uuidString)
                    var existing: CKRecord?
                    switch fetched[id] {
                    case .some(.success(let r)): existing = r
                    case .some(.failure(let e)) where Self.isUnknownItem(e): existing = nil
                    case .some(.failure(let e)): throw Self.map(e)
                    case .none: existing = nil
                    }
                    if let rec = try Self.apply(change, to: existing) {
                        toSave.append(rec)
                        changeOf[id] = change
                    }
                }
                var next = [RideChange]()
                let failures = try await save(toSave, db)
                for (id, e) in failures {
                    guard Self.isConflict(e), let change = changeOf[id] else { throw Self.map(e) }
                    next.append(change)
                }
                pending = next
            }
        }
    }

    // MARK: Einstellungen

    static func settingsID(_ doc: String) -> CKRecord.ID {
        CKRecord.ID(recordName: "settings-" + doc, zoneID: CloudKitConfig.zoneID)
    }

    static func settingsDocument(_ r: CKRecord) -> SettingsDocument? {
        guard let json = r[CloudKitConfig.Key.fields] as? String else { return nil }
        return try? JSONDecoder().decode(SettingsDocument.self, from: Data(json.utf8))
    }

    static func settingsJSON(_ doc: SettingsDocument) throws -> String {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return String(decoding: try e.encode(doc), as: UTF8.self)
    }

    func fetchSettings() async throws -> [String: SettingsDocument] {
        let db = try database()
        return try await wrap {
            let fetched: [CKRecord.ID: Result<CKRecord, Error>]
            do {
                fetched = try await db.records(for: SyncSettingsCatalog.documents.map(Self.settingsID))
            } catch where Self.isZoneMissing(error) {
                return [:]
            }
            var out = [String: SettingsDocument]()
            for doc in SyncSettingsCatalog.documents {
                switch fetched[Self.settingsID(doc)] {
                case .some(.success(let r)):
                    if let d = Self.settingsDocument(r) { out[doc] = d }
                case .some(.failure(let e)) where Self.isUnknownItem(e) || Self.isZoneMissing(e):
                    continue
                case .some(.failure(let e)):
                    throw Self.map(e)
                case .none:
                    continue
                }
            }
            return out
        }
    }

    /// Je Dokument: Server-Stand lesen, feldweise zusammenführen (neuerer Zeitstempel gewinnt), nur bei unverändertem
    /// Stand schreiben; sonst neu lesen (ersetzt die Transaktion von Firestore)
    func pushSettings(_ documents: [String: SettingsDocument]) async throws {
        let db = try database()
        try await wrap {
            try await ensureZone(db)
            var pending = documents
            var round = 0
            while !pending.isEmpty {
                round += 1
                guard round <= 4 else { throw SyncError.server(String(localized: "iCloud: Änderung kollidiert wiederholt.")) }
                let fetched = try await db.records(for: pending.keys.map(Self.settingsID))
                var toSave = [CKRecord]()
                var docOf = [CKRecord.ID: String]()
                for (name, doc) in pending {
                    let id = Self.settingsID(name)
                    let rec: CKRecord
                    var server = SettingsDocument()
                    var exists = false
                    switch fetched[id] {
                    case .some(.success(let r)):
                        rec = r
                        server = Self.settingsDocument(r) ?? SettingsDocument()
                        exists = true
                    case .some(.failure(let e)) where Self.isUnknownItem(e):
                        rec = CKRecord(recordType: CloudKitConfig.RecordType.settings, recordID: id)
                    case .some(.failure(let e)):
                        throw Self.map(e)
                    case .none:
                        rec = CKRecord(recordType: CloudKitConfig.RecordType.settings, recordID: id)
                    }
                    let merged = SyncMerge.mergeSettings(server, doc)
                    if exists, merged == server { continue }
                    rec[CloudKitConfig.Key.schema] = SyncSchema.version
                    rec[CloudKitConfig.Key.doc] = name
                    rec[CloudKitConfig.Key.fields] = try Self.settingsJSON(merged)
                    toSave.append(rec)
                    docOf[id] = name
                }
                var next = [String: SettingsDocument]()
                let failures = try await save(toSave, db)
                for (id, e) in failures {
                    guard Self.isConflict(e), let name = docOf[id] else { throw Self.map(e) }
                    next[name] = pending[name]
                }
                pending = next
            }
        }
    }

    // MARK: Einwilligungen (in der eigenen iCloud; heute nicht benutzt, Schnittstelle vollständig)

    static func consentID(_ kind: ConsentKind) -> CKRecord.ID {
        CKRecord.ID(recordName: "consent-" + kind.rawValue, zoneID: CloudKitConfig.zoneID)
    }

    static func fill(_ r: CKRecord, with c: ConsentRecord) {
        typealias K = CloudKitConfig.Key
        r[K.schema] = SyncSchema.version
        r[K.kind] = c.kind.rawValue
        r[K.granted] = c.granted ? 1 : 0
        r[K.textVersion] = c.textVersion
        r[K.locale] = c.locale
        r[K.decidedAt] = c.decidedAt
    }

    static func consent(from r: CKRecord) -> ConsentRecord? {
        typealias K = CloudKitConfig.Key
        guard let kind = (r[K.kind] as? String).flatMap(ConsentKind.init(rawValue:)),
              let version = r[K.textVersion] as? String, let at = r[K.decidedAt] as? Date else { return nil }
        return ConsentRecord(kind: kind, granted: (number(r[K.granted])?.intValue ?? 0) != 0, textVersion: version,
                             locale: r[K.locale] as? String ?? "", decidedAt: at)
    }

    func fetchConsents() async throws -> [ConsentRecord] {
        let db = try database()
        return try await wrap {
            let fetched: [CKRecord.ID: Result<CKRecord, Error>]
            do {
                fetched = try await db.records(for: ConsentKind.allCases.map(Self.consentID))
            } catch where Self.isZoneMissing(error) {
                return []
            }
            return ConsentKind.allCases.compactMap { kind in
                guard case .some(.success(let r)) = fetched[Self.consentID(kind)] else { return nil }
                return Self.consent(from: r)
            }
        }
    }

    func pushConsent(_ consent: ConsentRecord) async throws {
        let db = try database()
        try await wrap {
            try await ensureZone(db)
            let current = CKRecord(recordType: CloudKitConfig.RecordType.consent, recordID: Self.consentID(consent.kind))
            Self.fill(current, with: consent)
            let log = CKRecord(recordType: CloudKitConfig.RecordType.consentLog,
                               recordID: CKRecord.ID(recordName: "consentlog-" + UUID().uuidString,
                                                     zoneID: CloudKitConfig.zoneID))
            Self.fill(log, with: consent)
            if let e = try await save([current, log], db, policy: .allKeys).values.first { throw Self.map(e) }
        }
    }

    // MARK: Export und Löschen

    func exportAll() async throws -> SyncExport {
        let db = try database()
        let uid = try accountKey()
        return try await wrap {
            var rides = [SyncRide]()
            var settings = [String: SettingsDocument]()
            var consents = [ConsentRecord]()
            var token: CKServerChangeToken?
            var more = true
            while more {
                guard let page = try await Self.zoneChanges(db, since: token, limit: 200) else { break }
                for r in page.records {
                    switch r.recordType {
                    case CloudKitConfig.RecordType.ride:
                        if let ride = try? RideWireCodec.decode(try Self.wire(from: r)) { rides.append(ride) }
                    case CloudKitConfig.RecordType.settings:
                        if let name = r[CloudKitConfig.Key.doc] as? String, let d = Self.settingsDocument(r) { settings[name] = d }
                    case CloudKitConfig.RecordType.consent:
                        if let c = Self.consent(from: r) { consents.append(c) }
                    default:
                        continue
                    }
                }
                token = page.token
                more = page.more
            }
            rides.sort { ($0.record?.header.startDate ?? .distantPast) < ($1.record?.header.startDate ?? .distantPast) }
            return SyncExport(exportedAt: Date(), uid: uid, rides: rides, settings: settings, consents: consents,
                              entitlements: [])
        }
    }

    /// Eine Seite geänderter Records der Zone
    struct ZonePage {
        var records: [CKRecord]
        var token: CKServerChangeToken
        var more: Bool
    }

    /// Änderungen der Zone seit `token` (nil = Zone gibt es nicht). Gelöschte Records gibt es nicht: Fahrten werden
    /// zu Tombstones, gelöscht wird nur die ganze Zone.
    static func zoneChanges(_ db: CKDatabase, since token: CKServerChangeToken?, limit: Int) async throws -> ZonePage? {
        do {
            let c = try await db.recordZoneChanges(inZoneWith: CloudKitConfig.zoneID, since: token, desiredKeys: nil,
                                                   resultsLimit: limit)
            var records = [CKRecord]()
            for (_, result) in c.modificationResultsByID {
                if case .success(let modification) = result { records.append(modification.record) }
            }
            return ZonePage(records: records, token: c.changeToken, more: c.moreComing)
        } catch where isZoneMissing(error) {
            return nil
        }
    }

    /// Löscht die ganze Zone (Fahrten, Einstellungen, Einwilligungen); die Daten auf dem Gerät bleiben
    func deleteAllUserData() async throws {
        let db = try database()
        let uid = try accountKey()
        try await wrap {
            do {
                _ = try await db.deleteRecordZone(withID: CloudKitConfig.zoneID)
            } catch where Self.isZoneMissing(error) {
                // schon weg
            }
            zoneReady = false
            zoneDeletedRemotely = false
            ChangeTokenStore.save(ChangeTokenBook(), uid: uid)
        }
    }
}

/// Change Tokens je iCloud-Konto als Datei unter Application Support/Sync/<uid>.tokens.json (nicht in
/// UserDefaults: deren Änderungsmeldung löst einen Abgleich aus)
enum ChangeTokenStore {
    private static func url(uid: String) -> URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let safe = uid.filter { $0.isLetter || $0.isNumber }
        return base.appendingPathComponent("Sync", isDirectory: true).appendingPathComponent("\(safe).tokens.json")
    }

    static func load(uid: String) -> ChangeTokenBook {
        guard let url = url(uid: uid), let data = try? Data(contentsOf: url),
              let book = try? JSONDecoder().decode(ChangeTokenBook.self, from: data) else { return ChangeTokenBook() }
        return book
    }

    static func save(_ book: ChangeTokenBook, uid: String) {
        guard let url = url(uid: uid) else { return }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(book).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            ckLog.error("Change Tokens nicht gespeichert: \(error.localizedDescription, privacy: .public)")
        }
    }

    static func archive(_ token: CKServerChangeToken) -> Data? {
        try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
    }

    static func unarchive(_ data: Data) -> CKServerChangeToken? {
        try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data)
    }
}
