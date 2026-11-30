import Foundation
import Observation
import os
import RowCoachKit

/// Laden von Strecken vom Server (Katalog aktualisieren, Paket laden, entfernen). Ohne konfigurierten Server
/// (heute) meldet jeder Versuch „Server noch nicht verfügbar“; die Strecken im Katalog bleiben ausgegraut.
/// Server-Adresse: `UserDefaults` "courseServerURL" (Entwicklereinstellungen), sonst `defaultServer`.
@MainActor
@Observable
final class CourseDownloads {
    enum State: Equatable {
        case idle
        case downloading(Double)
        case failed(String)
    }

    static let serverKey = "courseServerURL"

    /// Standard-Server ohne Eintrag in den Entwicklereinstellungen: Cloudflare R2 (Bucket rowcoach-courses) unter
    /// courses.rowcoach.uk – Download ohne Übertragungskosten (Falk 28.11.2026; vorher Firebase Hosting rowcoach-dev).
    /// Öffentliche statische Dateien, kein Konto nötig (docs/STRECKEN-SERVER.md). Die Basis-Fassung fragt nie
    /// (AppEdition.courseDownloadsEnabled).
    static let defaultServer: URL? = URL(string: "https://courses.rowcoach.uk")

    private(set) var states: [String: State] = [:]
    private(set) var catalogError: String?
    @ObservationIgnored private var tasks: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private let library: CourseLibrary
    private let log = Logger(subsystem: "com.falkue.RowCoach", category: "Courses")

    init(library: CourseLibrary) {
        self.library = library
    }

    /// nil = kein Server; in der Basis-Fassung immer (AppEdition.courseDownloadsEnabled), dann keine Netzanfrage
    var serverURL: URL? {
        guard AppEdition.courseDownloadsEnabled else { return nil }
        let s = UserDefaults.standard.string(forKey: Self.serverKey)?.trimmingCharacters(in: .whitespaces) ?? ""
        return s.isEmpty ? Self.defaultServer : URL(string: s)
    }

    var hasServer: Bool { serverURL != nil }

    private var source: CoursePackageSource {
        serverURL.map { HTTPCoursePackageSource(baseURL: $0) } ?? NoCoursePackageSource()
    }

    func state(_ id: String) -> State { states[id] ?? .idle }

    /// Katalog vom Server holen (beim Öffnen der Streckenauswahl)
    func refreshCatalog() async {
        guard hasServer else { return }
        do {
            let c = try await source.fetchCatalog()
            library.storeCatalog(c)
            catalogError = nil
            Task { await fetchMissingPreviews(c) }
            log.info("Katalog geladen: \(c.courses.count, privacy: .public) Strecken")
        } catch where Self.isOffline(error) {
            // Offline/kein Empfang: still bleiben, der zuletzt geladene Katalog gilt weiter (Falk 29.11.2026:
            // keine Fehlermeldung, wenn die App im Hintergrund nachschaut und kein Netz hat)
            catalogError = nil
            log.info("Katalog: offline, letzter Stand bleibt")
        } catch {
            catalogError = Self.message(for: error)   // nur im Log/Entwicklerbereich, nie als Meldung
            log.error("Katalog laden fehlgeschlagen: \(String(describing: error), privacy: .public)")
        }
    }

    /// Vorschaubilder für Strecken, die erst nach dem App-Build auf den Server kamen: Im App-Paket (`_previews`)
    /// fehlen sie, die Kachel bliebe sonst leer (Falk 30.11.2026). Klein (~0,2 MB je Bild), nur fehlende, still bei
    /// Fehlern; Bilder von Strecken, die nicht mehr im Katalog stehen, werden entfernt.
    private func fetchMissingPreviews(_ c: CourseCatalog) async {
        guard let base = serverURL, let dl = library.downloadsURL else { return }
        let dir = dl.appendingPathComponent("previews")
        let wanted = Set(c.courses.compactMap { $0.preview == nil ? nil : "\($0.id).jpg" })
        for name in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] where !wanted.contains(name) {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
        }
        var added = 0
        for e in c.courses {
            guard let rel = e.preview, rel.hasPrefix("previews/"), !rel.contains(".."),
                  library.catalogPreviewURL(for: e) == nil else { continue }
            var req = URLRequest(url: base.appendingPathComponent(rel))
            req.timeoutInterval = 20
            guard let got = try? await URLSession.shared.data(for: req),
                  (got.1 as? HTTPURLResponse)?.statusCode == 200, !got.0.isEmpty else { continue }
            let data = got.0
            let dest = dl.appendingPathComponent(rel)
            try? FileManager.default.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
            if (try? data.write(to: dest, options: .atomic)) != nil { added += 1 }
        }
        if added > 0 {
            library.previewsChanged()
            log.notice("Vorschaubilder nachgeladen: \(added, privacy: .public)")
        }
    }

    /// Kein Netz, Flugmodus, Server nicht erreichbar, Zeitüberschreitung: kein Fehler, nur „später“
    static func isOffline(_ error: Error) -> Bool {
        guard let u = error as? URLError else { return false }
        switch u.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost,
             .dnsLookupFailed, .internationalRoamingOff, .dataNotAllowed, .callIsActive:
            return true
        default:
            return false
        }
    }

    /// Strecke laden (bzw. aktualisieren); danach ist sie fahrbar
    func download(_ entry: CourseCatalogEntry, quality: SceneQuality) {
        guard tasks[entry.id] == nil else { return }
        guard let root = library.downloadsURL else { return }
        guard hasServer else {
            states[entry.id] = .failed(String(localized: "Der Strecken-Server ist noch nicht verfügbar."))
            return
        }
        states[entry.id] = .downloading(0)
        let installer = CourseInstaller(root: root, source: source)
        let id = entry.id
        // Stufe des Geräts, sofern der Server sie anbietet
        let q = entry.bytesByQuality?[quality.rawValue] != nil ? quality.rawValue : SceneQuality.standard.rawValue
        tasks[id] = Task { [weak self] in
            do {
                try await installer.install(entry, quality: q) { p in
                    Task { @MainActor in self?.states[id] = .downloading(p.fraction) }
                }
                await MainActor.run {
                    self?.states[id] = .idle
                    self?.library.reload()
                }
            } catch is CancellationError {
                await MainActor.run { self?.states[id] = .idle }
            } catch {
                let msg = Self.message(for: error)
                await MainActor.run { self?.states[id] = .failed(msg) }
            }
            await MainActor.run { self?.tasks[id] = nil }
        }
    }

    func cancel(_ id: String) {
        tasks[id]?.cancel()
    }

    /// Geladene Strecke entfernen (Standardstrecken lassen sich nicht entfernen)
    func remove(_ id: String) async {
        guard let root = library.downloadsURL, !library.bundledIds.contains(id) else { return }
        try? await CourseInstaller(root: root, source: source).remove(courseId: id)
        library.reload()
    }

    private static func message(for error: Error) -> String {
        if isOffline(error) { return String(localized: "Gerade keine Internetverbindung. Laden geht, sobald du wieder online bist.") }
        switch error as? CoursePackageError {
        case .noServer?: return String(localized: "Der Strecken-Server ist noch nicht verfügbar.")
        case .checksumMismatch?, .sizeMismatch?: return String(localized: "Die Datei kam beschädigt an. Bitte erneut laden.")
        case .http(let status, _)?: return String(localized: "Server-Fehler \(Int(status)).")
        default: return String(localized: "Laden fehlgeschlagen. Bitte Internetverbindung prüfen.")
        }
    }
}
