import Foundation

/// Fassung der App (docs/APPSTORE.md „Editionen“). Zwei Targets in project.yml teilen sich die Quellen:
/// - `RowCoach` (Kompilier-Bedingung `EDITION_BASIC`): Store-Fassung 1.0 „Basis“, kostenlos, ohne eigenes Konto.
///   Firebase und GoogleSignIn sind nicht gelinkt, Firebase-Sync, `Race/` und `RacesView.swift` nicht kompiliert.
///   Netzanfragen: Streckenkatalog und Strecken-Downloads (courses.rowcoach.uk, ohne Personendaten) und, nur nach dem
///   Einschalten, die eigene iCloud.
/// - `RowCoachDev` (`EDITION_FULL`): voller Entwicklungsstand mit Konto, Synchronisation, Online-Rennen und
///   Strecken-Download.
///
/// Jede Online- oder Bezahlfunktion hängt an genau einem Schalter. Später kommt eine Funktion einzeln zurück
/// (Strecken-Paket, Abo, Rennen, Sync): Schalter hier auf eine Bedingung (z. B. Kauf) setzen, abhängige Dateien im
/// Basis-Target wieder aufnehmen (project.yml, `excludes`) und `#if EDITION_FULL` an den Aufrufstellen lösen.
enum AppEdition {
    #if EDITION_FULL
    static let isFull = true
    #else
    static let isFull = false
    #endif

    /// Name für Diagnose und Protokoll
    static var name: String { isFull ? "Dev" : "Basis" }

    /// Online-Rennen (Firebase Realtime Database) und Turniere mit virtuellen Teilnehmenden; Taste „Rennen“ im Tab
    /// Strecken. Basis: aus (die Rennen-Dateien sind dort gar nicht kompiliert).
    static let racesEnabled = isFull

    /// Online-Funktionen mit Konto vorhanden (Firebase-Konto für Rennen, Synchronisation). Basis: aus – die App
    /// stellt dort keine Netzanfrage.
    static let syncEnabled = isFull

    /// Synchronisation der Fahrten und Einstellungen über Firebase (Firestore), Forschungs-Einwilligung:
    /// vorerst aus (Falk 29.11.2026), später für Android. Der Code bleibt (Sync/Firestore*, SyncController,
    /// AccountSyncView); aus heisst: kein Abgleich, kein Schalter in der Oberfläche, und `FirebaseBootstrap` läuft beim
    /// Start nicht an, auch wenn `sync.accountActive` von früher gesetzt ist. Ein vorhandener Firebase-Abgleichsstand
    /// (Application Support/Sync/<uid>.json, `sync.enabled`) bleibt unangetastet. Die Anmeldung bleibt für die
    /// Online-Rennen (`firebaseAccountEnabled`), Firebase startet dann erst beim Öffnen der Rennen.
    static let firebaseSyncEnabled = false

    /// Firebase-Konto (Anmeldung) für Online-Rennen; erreichbar nur über „Rennen“. Basis: aus.
    static let firebaseAccountEnabled = racesEnabled

    /// iCloud-Synchronisation (CloudKit, private Datenbank des Nutzers; docs/SYNC.md „iCloud (CloudKit)“), kostenlos,
    /// Standard aus bis zum Schalter. In beiden Fassungen (Store seit Build 5, Falk 29.11.2026); einzige Netzanfrage
    /// der Store-Fassung, und nur nach dem Einschalten, an die eigene iCloud des Nutzers.
    static let iCloudSyncEnabled = true

    /// Strecken vom Server (courses.rowcoach.uk, Cloudflare R2, öffentliche statische Dateien ohne Konto): Katalog
    /// laden, ausgegraute „ladbar“-Kacheln, Download, Entfernen (Streckenauswahl, Einstellungen → Geladene Strecken).
    /// In beiden Fassungen (Store ab Build 6, Falk 29.11.2026), vorerst ohne Kauf: alle Strecken frei. Vor einem
    /// App-Store-Release mit dem Strecken-Paket (einmalig) hier an `purchasesEnabled`/den Kauf koppeln.
    static let courseDownloadsEnabled = true

    /// Käufe und Abo (StoreKit). Heute in keiner Fassung aktiv; Platzhalter für die Freischaltung später.
    static let purchasesEnabled = false

    /// „Ohne Rudergerät ausprobieren (Demo)“ im Geräte-Bereich: eingebauter Simulator, auch im Release (App Review
    /// ohne PM5). Demofahrten zählen nie in Statistik, Bestzeiten, Plan oder Apple Health (Gerätequelle Simulator).
    static let demoModeAvailable = true

    /// Testbetrieb über Startargumente (`-demoCourse`, `-demoRace`, `-seedDemoHistory`, `-simulateFTMS` …):
    /// in Debug-Builds und in der Dev-Fassung. Im Basis-Release nur `-photoMode` (Screenshots).
    static var testArgumentsEnabled: Bool {
        #if DEBUG || EDITION_FULL
        return true
        #else
        return false
        #endif
    }

    /// Startargumente, die auch im Basis-Release gelten
    static let releaseArguments: Set<String> = ["photoMode"]

    /// Basis-Release: alle Testbetriebs-Startargumente verwerfen (sie landen sonst über die Argument-Domäne in
    /// `UserDefaults.standard`), nur `releaseArguments` behalten. Ganz am Anfang von `RowCoachApp.init` aufrufen.
    /// Store-Nutzer können keine Startargumente übergeben; das hier hält auch Builds aus Xcode sauber.
    static func applyLaunchArgumentPolicy() {
        guard !testArgumentsEnabled else { return }
        let defaults = UserDefaults.standard
        let domain = UserDefaults.argumentDomain
        let current = defaults.volatileDomain(forName: domain)
        guard !current.isEmpty else { return }
        let kept = current.filter { releaseArguments.contains($0.key) }
        defaults.removeVolatileDomain(forName: domain)
        if !kept.isEmpty { defaults.setVolatileDomain(kept, forName: domain) }
    }
}

/// Öffentliche Seiten der App (GitHub Pages aus `docs/site/`, docs/APPSTORE.md). Dieselben Adressen stehen in App
/// Store Connect (Datenschutz-URL, Support-URL). Öffnen im Browser, keine Netzanfrage der App selbst.
enum AppLinks {
    static let site = URL(string: "https://rowcoach.uk/")!
    static let privacy = URL(string: "https://rowcoach.uk/privacy.html")!
    static let support = URL(string: "https://rowcoach.uk/support.html")!
}
