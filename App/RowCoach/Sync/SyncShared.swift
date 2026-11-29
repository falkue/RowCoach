import Foundation
import RowCoachKit

// Gemeinsame Teile der Synchronisation (Firebase und iCloud), seit 29.11.2026 eigene Datei: die Store-Fassung
// kompiliert die iCloud-Synchronisation ohne die Firebase-Dateien (SyncController, Firebase*, Firestore*, AccountSyncView).

/// Mitteilungen der Synchronisation
enum SyncNotifications {
    /// Einstellungen vom Server wurden in UserDefaults übernommen (Stores mit eigenem Zwischenstand neu laden)
    static let settingsApplied = Notification.Name("RowCoachSync.settingsApplied")
    /// Fahrten anderer Geräte wurden im Verlauf gespeichert (Startbildschirm rechnet über @Query ohnehin neu; das
    /// Fenster „Neue Schwelle erkannt“ wartet kurz nach dem Start bzw. der Rückkehr darauf)
    static let ridesApplied = Notification.Name("RowCoachSync.ridesApplied")
}

/// Schlüssel und Textfassungen der Online-Funktion „Konto & Synchronisation“ (docs/SYNC.md)
enum SyncSettings {
    /// Synchronisation an (Standard aus)
    static let enabledKey = "sync.enabled"
    /// Auf diesem Gerät ist jemand angemeldet: nur dann richtet die App Firebase beim Start ein
    static let accountActiveKey = "sync.accountActive"
    /// Geräte-Id der Hybrid Logical Clock
    static let nodeKey = "sync.node"
    /// Lokaler Spiegel der Forschungs-Einwilligung (Standard aus) und Zeitpunkt
    static let researchKey = "sync.researchConsent"
    static let researchAtKey = "sync.researchConsentAt"
    /// Anmelden/Registrieren heisst „ich will synchronisieren“: sobald das Konto schreiben darf (E-Mail bestätigt),
    /// schaltet die App die Synchronisation selbst ein – kein zweiter Schritt nötig (Falk, 27.11.2026)
    static let autoEnableKey = "sync.autoEnableAfterSignIn"

    /// Fassungen der Einwilligungstexte (ändert sich der Text, steigt die Fassung; gespeichert wird die gezeigte)
    static let syncConsentVersion = "sync-2026-11"
    static let researchConsentVersion = "research-2026-11"

    static var syncConsentText: String {
        String(localized: "Mit dem Einschalten speichert RowCoach deine Fahrten (mit Puls, Tempo und Leistung), dein Profil und deine Trainingseinstellungen in deinem Konto, damit sie auf all deinen Geräten gleich sind. Die Daten liegen bei Google Firebase in Zürich; die Anmeldedaten (E-Mail-Adresse) verwaltet Firebase Authentication, auch ausserhalb der Schweiz. Pulsdaten sind Gesundheitsdaten: Du willigst ein, dass sie dafür gespeichert werden. Ausschalten und alle Server-Daten löschen geht jederzeit.")
    }

    static var researchConsentText: String {
        String(localized: "Ich willige ein, dass meine auf dem Server gespeicherten Trainingsdaten (Fahrten mit Tempo, Leistung, Schlagzahl und Puls, Belastung, Trainingsplan) für Forschung zu Training und Motivation ausgewertet werden. Veröffentlicht werden nur anonymisierte oder zusammengefasste Ergebnisse, nie Angaben, die auf mich schliessen lassen. Die Einwilligung ist freiwillig, ändert nichts an der App und lässt sich hier jederzeit widerrufen.")
    }

    static var node: String {
        if let n = UserDefaults.standard.string(forKey: nodeKey) { return n }
        let n = HybridTimestamp.randomNode()
        UserDefaults.standard.set(n, forKey: nodeKey)
        return n
    }
}

/// Texte zu Synchronisationsfehlern (beide Ziele)
enum SyncMessages {
    static func message(_ error: Error) -> String {
        guard let e = error as? SyncError else { return error.localizedDescription }
        switch e {
        case .notSignedIn: return String(localized: "Nicht angemeldet.")
        case .unavailable: return String(localized: "In diesem Build ist kein Server eingerichtet.")
        case .invalidCredentials: return String(localized: "E-Mail-Adresse oder Passwort stimmt nicht.")
        case .emailInUse: return String(localized: "Für diese E-Mail-Adresse gibt es schon ein Konto.")
        case .weakPassword: return String(localized: "Das Passwort ist zu kurz (mindestens 6 Zeichen).")
        case .emailNotVerified: return String(localized: "E-Mail-Adresse noch nicht bestätigt.")
        case .needsAppUpdate: return String(localized: "Auf dem Server liegen Daten einer neueren App-Version. Bitte RowCoach aktualisieren.")
        case .network: return String(localized: "Keine Verbindung. Der Abgleich läuft beim nächsten Mal.")
        case .server(let s): return s
        case .quotaExceeded: return String(localized: "Der Speicher deines Kontos ist voll.")
        case .rateLimited: return String(localized: "Der Server bittet um eine Pause. Der Abgleich läuft gleich von selbst weiter.")
        }
    }
}
