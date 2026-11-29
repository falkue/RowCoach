import Foundation
import CloudKit
import CryptoKit
import RowCoachKit

/// `AuthProvider` für iCloud (docs/SYNC.md „iCloud (CloudKit)“): angemeldet ist, wer auf dem Gerät bei iCloud
/// angemeldet ist (`CKContainer.accountStatus == .available`). Die Logik („ohne Freigabe keine Anfrage“,
/// Zwischenspeicher, Kontowechsel) steckt im Kit (`PlatformAccountAuthProvider`); hier nur die CloudKit-Abfrage.
///
/// Die uid ist ein Hash der Record-ID des iCloud-Nutzers in unserem Container: stabil je Apple-ID und Container,
/// nicht personenbezogen (kein Name, keine E-Mail). Ein anderes iCloud-Konto ergibt eine andere uid und damit einen
/// eigenen Abgleichsstand (wie beim Kontowechsel in docs/SYNC.md).
final class CloudKitAuthProvider: AuthProvider {
    let account: PlatformAccountAuthProvider

    /// zuletzt bekannter Schlüssel (nur für Abgleiche ohne Netz; `CKAccountChanged` löscht ihn)
    static let lastKeyDefaultsKey = "icloud.lastAccountKey"

    init(isEnabled: @escaping @Sendable () -> Bool) {
        account = PlatformAccountAuthProvider(provider: "icloud", isEnabled: isEnabled,
                                              resolve: { await CloudKitAuthProvider.resolve() })
    }

    var lastStatus: PlatformAccountStatus? { account.lastStatus }
    var cachedAccountKey: String? { account.cachedAccountKey }

    /// Zwischenspeicher verwerfen (Rückkehr in den Vordergrund: jemand könnte in den Einstellungen das Konto gewechselt
    /// haben)
    func invalidate() { account.invalidate() }

    /// `CKAccountChanged`: Konto gewechselt, abgemeldet oder angemeldet
    func accountChanged() {
        UserDefaults.standard.removeObject(forKey: Self.lastKeyDefaultsKey)
        account.invalidate()
    }

    /// Fragt CloudKit; wird nur aufgerufen, wenn „Mit iCloud synchronisieren“ an ist (Kit-Provider prüft das vorher)
    static func resolve() async -> PlatformAccountStatus {
        let container = CloudKitConfig.container()
        let status: CKAccountStatus
        do {
            status = try await container.accountStatus()
        } catch {
            return .unknown
        }
        switch status {
        case .available:
            do {
                let id = try await container.userRecordID()
                let key = accountKey(recordName: id.recordName)
                // nur bei Änderung schreiben (jede Änderung in UserDefaults stösst sonst einen Abgleich an)
                if UserDefaults.standard.string(forKey: lastKeyDefaultsKey) != key {
                    UserDefaults.standard.set(key, forKey: lastKeyDefaultsKey)
                }
                return .available(accountKey: key)
            } catch {
                // ohne Netz: zuletzt bekannter Schlüssel, damit lokale Änderungen schon gestempelt werden
                if let key = UserDefaults.standard.string(forKey: lastKeyDefaultsKey) { return .available(accountKey: key) }
                return .unknown
            }
        case .noAccount:
            return .noAccount
        case .restricted:
            return .restricted
        case .temporarilyUnavailable:
            return .temporarilyUnavailable
        case .couldNotDetermine:
            return .unknown
        @unknown default:
            return .unknown
        }
    }

    /// „icloud“ + 32 Hex-Zeichen aus SHA-256 (nur Buchstaben und Ziffern: Dateiname des Abgleichsstands)
    static func accountKey(recordName: String) -> String {
        let digest = SHA256.hash(data: Data(("rowcoach-icloud|" + recordName).utf8))
        return "icloud" + digest.prefix(16).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: AuthProvider

    func currentUser() async -> SyncUser? { await account.currentUser() }
    func signIn(email: String, password: String) async throws -> SyncUser { try await account.signIn(email: email, password: password) }
    func register(email: String, password: String) async throws -> SyncUser { try await account.register(email: email, password: password) }
    func sendEmailVerification() async throws { try await account.sendEmailVerification() }
    func sendPasswordReset(email: String) async throws { try await account.sendPasswordReset(email: email) }
    func reload() async throws -> SyncUser? { try await account.reload() }
    func signOut() async throws { try await account.signOut() }
    func deleteAccount() async throws { try await account.deleteAccount() }
}
