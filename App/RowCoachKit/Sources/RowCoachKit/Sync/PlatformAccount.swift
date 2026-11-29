import Foundation

// Konto, das die Plattform stellt (iCloud über CloudKit, docs/SYNC.md „iCloud (CloudKit)“). Nur Foundation: die
// CloudKit-Aufrufe stecken in der iOS-Hülle (App/RowCoach/Sync/CloudKit*.swift) und kommen hier als Closure an.
// Hier liegt die Logik, die sich auf Linux testen lässt: „ohne Freigabe keine Anfrage“, Zwischenspeicher,
// Kontowechsel, und die Zuordnung von Change Tokens zu den Zeit-Cursorn der `SyncEngine`.

/// Stand des Plattform-Kontos (entspricht `CKAccountStatus`)
public enum PlatformAccountStatus: Equatable, Sendable {
    /// angemeldet; `accountKey` ist ein stabiler, nicht personenbezogener Schlüssel (z. B. Hash der Record-ID
    /// des Nutzers), nie Name oder E-Mail
    case available(accountKey: String)
    /// auf dem Gerät ist niemand bei iCloud angemeldet
    case noAccount
    /// Bildschirmzeit/MDM verbietet iCloud
    case restricted
    /// iCloud gerade nicht verfügbar (z. B. Anmeldung läuft, Bestätigung nötig)
    case temporarilyUnavailable
    /// nicht feststellbar (z. B. offline beim ersten Mal)
    case unknown
}

/// `AuthProvider` für ein Konto der Plattform: angemeldet ist, wer auf dem Gerät bei iCloud angemeldet ist. Die App
/// meldet niemanden an oder ab; E-Mail-Anmeldung und Konto löschen gibt es hier nicht (`unavailable`).
///
/// „Ohne Freigabe keine Anfrage“: Solange `isEnabled()` false ist, ruft der Provider `resolve` nie auf (keine
/// CloudKit-Anfrage, auch kein `accountStatus`). Ein gefundenes Konto bleibt zwischengespeichert, bis `invalidate()`
/// läuft (Kontowechsel `CKAccountChanged`, Rückkehr in den Vordergrund).
public final class PlatformAccountAuthProvider: AuthProvider, @unchecked Sendable {
    /// Anbieterkennung in `SyncUser.providers` (nicht "password", damit `canWrite` gilt)
    public let provider: String
    private let isEnabled: @Sendable () -> Bool
    private let resolve: @Sendable () async -> PlatformAccountStatus
    private let lock = NSLock()
    private var cached: String?
    private var _lastStatus: PlatformAccountStatus?
    private var _resolveCount = 0

    public init(provider: String = "icloud", isEnabled: @escaping @Sendable () -> Bool,
                resolve: @escaping @Sendable () async -> PlatformAccountStatus) {
        self.provider = provider
        self.isEnabled = isEnabled
        self.resolve = resolve
    }

    /// Wie oft das Konto bei der Plattform abgefragt wurde (Tests: bleibt 0 ohne Freigabe)
    public var resolveCount: Int { lock.withLock { _resolveCount } }
    /// Ergebnis der letzten Abfrage (für die Anzeige: „iCloud nicht angemeldet“ usw.); nil = nie gefragt
    public var lastStatus: PlatformAccountStatus? { lock.withLock { _lastStatus } }
    /// zwischengespeicherter Schlüssel (fragt nicht)
    public var cachedAccountKey: String? { lock.withLock { cached } }

    /// Zwischenspeicher verwerfen: der nächste Zugriff fragt die Plattform neu
    public func invalidate() {
        lock.withLock { cached = nil }
    }

    public func currentUser() async -> SyncUser? {
        guard isEnabled() else { return nil }
        if let key = cachedAccountKey { return user(key) }
        lock.withLock { _resolveCount += 1 }
        let status = await resolve()
        lock.withLock {
            _lastStatus = status
            if case .available(let key) = status { cached = key } else { cached = nil }
        }
        if case .available(let key) = status { return user(key) }
        return nil
    }

    private func user(_ key: String) -> SyncUser {
        SyncUser(uid: key, email: nil, emailVerified: true, providers: [provider])
    }

    public func signIn(email: String, password: String) async throws -> SyncUser { throw SyncError.unavailable }
    public func register(email: String, password: String) async throws -> SyncUser { throw SyncError.unavailable }
    public func sendEmailVerification() async throws { throw SyncError.unavailable }
    public func sendPasswordReset(email: String) async throws { throw SyncError.unavailable }

    public func reload() async throws -> SyncUser? {
        invalidate()
        return await currentUser()
    }

    /// Abmelden geht nur in den iOS-Einstellungen; hier nur den Zwischenspeicher leeren
    public func signOut() async throws { invalidate() }
    public func deleteAccount() async throws { throw SyncError.unavailable }
}

/// Ordnet Change Tokens (CloudKit: `CKServerChangeToken`, archiviert) den Zeit-Cursorn zu, mit denen die
/// `SyncEngine` Fahrten holt (`SyncBackend.fetchRides(since:)`). Der Cursor ist hier nur ein eindeutiger Name für
/// einen Token. So bleibt die Engine unverändert und es geht trotzdem nichts verloren:
///
/// - Das Backend legt nach jeder geholten Seite den neuen Token unter einem neuen, streng wachsenden Cursor ab und
///   gibt diesen Cursor zurück; die Engine speichert ihn in ihrem Abgleichsstand.
/// - Beim nächsten Holen sucht das Backend den Token zum Cursor der Engine. Kennt es den Cursor nicht (Abgleichsstand
///   nicht gespeichert, Absturz, anderes Konto, Token verworfen), holt es alles von vorn. Das kostet nur Zeit:
///   Zusammenführen ist idempotent.
/// - Ohne Cursor (erster Abgleich, nach „iCloud-Daten löschen“) beginnt es immer ohne Token.
public struct ChangeTokenBook: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var cursor: Date
        public var token: Data
    }

    public private(set) var entries: [Entry] = []
    /// so viele Einträge bleiben (ältere Cursor holen dann alles neu)
    public static let keep = 8

    public init() {}

    /// Token zum Cursor der Engine; nil = von vorn holen
    public func token(for cursor: Date?) -> Data? {
        guard let cursor else { return nil }
        return entries.last { abs($0.cursor.timeIntervalSince(cursor)) < 0.0005 }?.token
    }

    /// Neuen Token ablegen; liefert den Cursor, unter dem er liegt (ms-genau, streng grösser als alle bisherigen
    /// und als `previous`)
    public mutating func record(_ token: Data, previous: Date?, now: Date) -> Date {
        var cursor = Date(timeIntervalSince1970: (now.timeIntervalSince1970 * 1000).rounded(.down) / 1000)
        let floor = [entries.last?.cursor, previous].compactMap { $0 }.max()
        if let floor, cursor.timeIntervalSince(floor) < 0.001 {
            cursor = Date(timeIntervalSince1970: ((floor.timeIntervalSince1970 * 1000).rounded() + 1) / 1000)
        }
        entries.append(Entry(cursor: cursor, token: token))
        if entries.count > Self.keep { entries.removeFirst(entries.count - Self.keep) }
        return cursor
    }

    public mutating func reset() { entries = [] }
}
