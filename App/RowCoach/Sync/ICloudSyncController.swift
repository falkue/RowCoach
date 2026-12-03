import Foundation
import CloudKit
import Observation
import os
import SwiftData
import RowCoachKit

/// Schlüssel der iCloud-Synchronisation (nicht an den Hauptthread gebunden: die Engine liest den Schalter)
enum ICloudSyncSettings {
    /// „Mit iCloud synchronisieren“ (Standard aus). Eigener Schlüssel, unabhängig vom früheren Firebase-Schalter
    /// `sync.enabled`.
    static let enabledKey = "icloud.enabled"

    static var isOn: Bool { UserDefaults.standard.bool(forKey: enabledKey) }
}

/// Steuert die iCloud-Synchronisation (docs/SYNC.md „iCloud (CloudKit)“) für die Oberfläche: Schalter, Auslöser,
/// Status. Zusammengeführt wird in der `SyncEngine` (Kit), dieselbe wie für Firebase; hier nur Auslöser (Start, App
/// wird aktiv, gespeicherte Fahrt, geänderte Einstellung, „Jetzt abgleichen“, Kontowechsel) und Texte.
///
/// Ohne Freigabe keine Anfrage: Solange der Schalter aus ist, entsteht weder Engine noch CloudKit-Container, und es
/// gibt keine Anfrage an CloudKit, auch kein `accountStatus`. Keine Push-Abos (keine Push-Berechtigung nötig):
/// abgeglichen wird beim Start, bei der Rückkehr in den Vordergrund, nach jeder gespeicherten Fahrt und nach
/// geänderten Einstellungen.
@MainActor
@Observable
final class ICloudSyncController {
    static let shared = ICloudSyncController()

    /// Was den Abgleich gerade hindert (für Status und Hinweis)
    enum Problem: Equatable {
        case noAccount, restricted, temporarilyUnavailable, unknownAccount
        case quotaFull, offline, rateLimited, needsUpdate
        case other(String)
    }

    private(set) var enabled = ICloudSyncSettings.isOn
    private(set) var isWorking = false
    private(set) var lastSync: Date?
    private(set) var pendingRides = 0
    private(set) var problem: Problem?
    var infoMessage: String?

    @ObservationIgnored private var localStore: AppSyncStore?
    @ObservationIgnored private var engine: SyncEngine?
    @ObservationIgnored private var auth: CloudKitAuthProvider?
    @ObservationIgnored private var backend: CloudKitSyncBackend?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var noteTask: Task<Void, Never>?
    @ObservationIgnored private var syncTask: Task<Void, Never>?

    private init() {}

    /// In dieser Fassung vorhanden? (AppEdition.iCloudSyncEnabled)
    var isAvailable: Bool { AppEdition.iCloudSyncEnabled }

    /// Beim Start (RowCoachApp): nur wenn der Schalter schon an ist, abgleichen
    func attach(store: WorkoutStore) {
        guard AppEdition.iCloudSyncEnabled, localStore == nil else { return }
        localStore = AppSyncStore(store: store)
        if enabled, ensureEngine() != nil { scheduleSync(after: 2) }
    }

    @discardableResult
    private func ensureEngine() -> SyncEngine? {
        if let engine { return engine }
        guard AppEdition.iCloudSyncEnabled, let localStore else { return nil }
        let isOn: @Sendable () -> Bool = { ICloudSyncSettings.isOn }
        let auth = CloudKitAuthProvider(isEnabled: isOn)
        let backend = CloudKitSyncBackend(auth: auth)
        let e = SyncEngine(auth: auth, backend: backend, store: localStore, node: SyncSettings.node, isEnabled: isOn)
        self.auth = auth
        self.backend = backend
        engine = e
        startObserving()
        return e
    }

    // MARK: Auslöser

    private func startObserving() {
        guard observers.isEmpty else { return }
        let nc = NotificationCenter.default
        // neue/geänderte/gelöschte Fahrt (jeder SwiftData-Kontext)
        observers.append(nc.addObserver(forName: ModelContext.didSave, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.localChange(ride: true) }
        })
        observers.append(nc.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.localChange(ride: false) }
        })
        // anderes iCloud-Konto, abgemeldet oder angemeldet: eigener Abgleichsstand je Konto (uid)
        observers.append(nc.addObserver(forName: .CKAccountChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.accountChanged() }
        })
    }

    private func localChange(ride: Bool) {
        guard enabled, localStore?.isApplying == false, let engine else { return }
        noteTask?.cancel()
        noteTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            await engine.noteLocalChanges()
        }
        // Fahrten nach 15 s, Einstellungen nach 5 s abgleichen (wie bei Firebase)
        scheduleSync(after: ride ? 15 : 5)
    }

    private func accountChanged() {
        auth?.accountChanged()
        backend?.accountChanged()
        guard enabled else { return }
        scheduleSync(after: 2)
    }

    private func scheduleSync(after seconds: Double) {
        syncTask?.cancel()
        syncTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await self.syncNow()
        }
    }

    /// App kommt in den Vordergrund: Konto neu prüfen (könnte in den Einstellungen gewechselt sein), abgleichen
    func appBecameActive() {
        guard enabled, engine != nil else { return }
        auth?.invalidate()
        scheduleSync(after: 1)
    }

    // MARK: Abgleich

    /// Einmal je Gerät (Build 9): Daten in iCloud aus Fassungen, die noch Puls, Körpergewicht und Herzprofil
    /// mitschickten, löschen; der folgende Abgleich lädt alles ohne Gesundheitsdaten neu hoch (jedes Gerät lädt dabei
    /// alle Fahrten hoch, die es kennt).
    static let healthPurgeKey = "icloud.healthDataRemoved.v1"
    private static let log = Logger(subsystem: "com.falkue.RowCoach", category: "Sync")

    func syncNow() async {
        guard enabled, let engine = ensureEngine(), !isWorking else { return }
        isWorking = true
        if !UserDefaults.standard.bool(forKey: Self.healthPurgeKey) {
            do {
                try await engine.deleteServerData()
                UserDefaults.standard.set(true, forKey: Self.healthPurgeKey)
                Self.log.notice("iCloud: alte Daten mit Gesundheitsdaten entfernt, lade neu hoch")
            } catch {
                Self.log.error("iCloud: Bereinigung fehlgeschlagen, nächster Versuch beim nächsten Abgleich")
            }
        }
        let outcome = await engine.sync()
        isWorking = false
        switch outcome {
        case .synced:
            problem = nil
        case .signedOut:
            problem = Self.problem(for: auth?.lastStatus)
        case .failed(let e):
            await handle(e)
        case .notVerified, .disabled, .busy:
            break
        }
        await refreshStatus()
    }

    private func handle(_ error: SyncError) async {
        if backend?.consumeZoneDeleted() == true {
            // Auf einem anderen Gerät „Daten in iCloud löschen“ (oder in den iOS-Einstellungen gelöscht): hier auch
            // ausschalten und den Abgleichsstand verwerfen, sonst lüde dieses Gerät alles wieder hoch
            try? await engine?.deleteServerData()
            setFlag(false)
            problem = nil
            infoMessage = String(localized: "Die Daten in iCloud wurden auf einem anderen Gerät gelöscht. Die Synchronisation ist ausgeschaltet; auf diesem Gerät bleibt alles erhalten.")
            return
        }
        switch error {
        case .notSignedIn:
            auth?.invalidate()
            problem = .noAccount
        case .quotaExceeded:
            problem = .quotaFull
        case .network:
            problem = .offline
        case .rateLimited(let after):
            problem = .rateLimited
            scheduleSync(after: max(5, min(after, 3600)))
        case .needsAppUpdate:
            problem = .needsUpdate
        case .server(let s):
            problem = .other(s)
        default:
            problem = .other(SyncMessages.message(error))
        }
    }

    static func problem(for status: PlatformAccountStatus?) -> Problem? {
        switch status {
        case .some(.noAccount): return .noAccount
        case .some(.restricted): return .restricted
        case .some(.temporarilyUnavailable): return .temporarilyUnavailable
        case .some(.unknown), .none: return .unknownAccount
        case .some(.available): return nil
        }
    }

    private func refreshStatus() async {
        guard enabled, let engine, let s = await engine.status() else {
            lastSync = nil
            pendingRides = 0
            return
        }
        lastSync = s.lastSync
        pendingRides = s.pendingRides
    }

    private func setFlag(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: ICloudSyncSettings.enabledKey)
        enabled = on
    }

    /// Schalter „Mit iCloud synchronisieren“
    func setEnabled(_ on: Bool) async {
        infoMessage = nil
        problem = nil
        setFlag(on)
        if on {
            guard ensureEngine() != nil else { return }
            auth?.invalidate()
            await syncNow()
        } else {
            syncTask?.cancel()
            noteTask?.cancel()
            lastSync = nil
            pendingRides = 0
        }
    }

    /// Löscht die Zone in iCloud (alle Fahrten, Einstellungen); die Daten auf dem Gerät bleiben. Danach ist die
    /// Synchronisation aus, sonst lüde der nächste Abgleich alles wieder hoch.
    func deleteICloudData() async {
        guard enabled, let engine = ensureEngine(), !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        syncTask?.cancel()
        do {
            try await engine.deleteServerData()
            setFlag(false)
            problem = nil
            lastSync = nil
            pendingRides = 0
            infoMessage = String(localized: "Die Daten in iCloud sind gelöscht. Auf diesem Gerät bleibt alles erhalten. Die Synchronisation ist ausgeschaltet.")
        } catch {
            await handle((error as? SyncError) ?? .server(error.localizedDescription))
        }
    }

    // MARK: Texte

    /// Kurzer Status: aus / läuft / zuletzt abgeglichen / Problem
    var statusText: String {
        if !enabled { return String(localized: "Aus") }
        if isWorking { return String(localized: "Läuft …") }
        if let problem { return Self.title(problem) }
        guard let last = lastSync else { return String(localized: "Noch nicht abgeglichen") }
        if Calendar.current.isDateInToday(last) {
            let time = last.formatted(date: .omitted, time: .shortened)
            return String(localized: "Zuletzt abgeglichen um \(time)")
        }
        let day = last.formatted(date: .abbreviated, time: .shortened)
        return String(localized: "Zuletzt abgeglichen am \(day)")
    }

    /// Hinweis zum Problem (was zu tun ist)
    var problemHint: String? { problem.map(Self.hint) }

    static func title(_ p: Problem) -> String {
        switch p {
        case .noAccount: return String(localized: "iCloud nicht angemeldet")
        case .restricted: return String(localized: "iCloud eingeschränkt")
        case .temporarilyUnavailable: return String(localized: "iCloud gerade nicht verfügbar")
        case .unknownAccount: return String(localized: "iCloud nicht erreichbar")
        case .quotaFull: return String(localized: "iCloud-Speicher voll")
        case .offline: return String(localized: "Keine Verbindung")
        case .rateLimited: return String(localized: "Kurze Pause")
        case .needsUpdate: return String(localized: "Bitte RowCoach aktualisieren")
        case .other: return String(localized: "Fehler beim Abgleich")
        }
    }

    static func hint(_ p: Problem) -> String {
        switch p {
        case .noAccount:
            return String(localized: "In den Einstellungen bei iCloud anmelden. Danach gleicht RowCoach von selbst ab.")
        case .restricted:
            return String(localized: "iCloud ist auf diesem Gerät gesperrt (Bildschirmzeit oder Geräteverwaltung).")
        case .temporarilyUnavailable:
            return String(localized: "Bitte in den Einstellungen bei iCloud nachsehen, ob die Anmeldung bestätigt werden muss.")
        case .unknownAccount:
            return String(localized: "Der iCloud-Status liess sich nicht feststellen. Der Abgleich läuft beim nächsten Mal.")
        case .quotaFull:
            return String(localized: "Dein iCloud-Speicher ist voll. Gib in den Einstellungen Speicher frei oder erweitere ihn; bis dahin bleibt alles auf diesem Gerät.")
        case .offline:
            return String(localized: "Der Abgleich läuft beim nächsten Mal.")
        case .rateLimited:
            return String(localized: "iCloud bittet um eine Pause. Der Abgleich läuft gleich von selbst weiter.")
        case .needsUpdate:
            return String(localized: "In iCloud liegen Daten einer neueren App-Version.")
        case .other(let s):
            return s
        }
    }
}
