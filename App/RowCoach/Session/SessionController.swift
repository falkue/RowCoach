import Foundation
import os
import Observation
import RowCoachKit

/// Verbindet DeviceManager.snapshot → RowingSession → HealthService und Verlaufsspeicher.
///
/// Ablauf: `prepare(course:)` beim Öffnen des Ruderbildschirms → erster Schlag startet die Fahrt und die
/// Health-Aufzeichnung → Pausen werden an Health gemeldet → im Ziel (oder bei „Beenden“) wird das Training
/// im Verlauf gespeichert und in Apple Health abgeschlossen.
/// Mit einem Trainingsprogramm (`prepare(course:plan:)`) führt `PlanEngine` durch die Phasen; das Training endet
/// mit der letzten Phase, gespeichert wird mit `workoutPlanId` und Werten je Phase (auch im Sicherungspunkt).
/// Während der Fahrt schreibt der Controller etwa alle 10 s (und bei Pause) einen Sicherungspunkt
/// (`CheckpointStore`); beim normalen Ende wird er gelöscht. Bleibt er liegen (Akku leer, App beendet oder abgestürzt),
/// übernimmt `WorkoutRecovery` das Training beim nächsten Start.
@MainActor
@Observable
final class SessionController {
    enum Phase: Equatable {
        /// kein Ruderbildschirm offen
        case idle
        /// Fahrt läuft (bereit, rudert oder Pause; siehe `session.state`)
        case active
        /// Ziel erreicht, Training wird gespeichert
        case saving
        /// gespeichert, Zusammenfassung anzeigen
        case done
    }

    private(set) var phase: Phase = .idle
    private(set) var course: Course?
    private(set) var session: RowingSession?
    /// Ergebnis nach dem Ziel
    private(set) var record: WorkoutRecord?
    private(set) var healthSaved = false
    /// Hinweis zu Apple Health (z. B. nicht verbunden)
    private(set) var healthNote: String?
    /// Fahrt war zu kurz (unter 100 m oder 1 min, `RideSaveRule`) und wurde nicht gespeichert
    private(set) var discardedTooShort = false
    /// Dialog „Fahrt beenden“ offen: die Fahrt ist angehalten (`RowingSession.hold`)
    var isHeld: Bool { session?.isHeld ?? false }
    /// letzter fertiger Split (für die kurze Einblendung im HUD)
    private(set) var lastSplit: SplitTime?
    private(set) var lastSplitAt: Date?
    private(set) var turnReachedAt: Date?

    /// Abfrage der Belastung (1–10) in der Zusammenfassung nach der Fahrt
    enum EffortPrompt: Equatable {
        /// Auswahl zeigen (vorausgewählt: Einschätzung der App)
        case asking
        /// eigene Belastung wird gespeichert
        case saving
        /// gespeichert (im Verlauf und, wenn möglich, in Apple Health)
        case saved
        /// übersprungen; nichts als eigene Einschätzung geschrieben
        case skipped
    }
    private(set) var effortPrompt: EffortPrompt = .asking
    /// Hinweis nach dem Speichern der Belastung (nur bei Problemen)
    private(set) var effortNote: String?

    // Training (Trainingsprogramm auf der Strecke; nil = frei rudern)
    /// gewähltes Programm
    private(set) var plan: WorkoutPlan?
    /// Zieltempo der Tempo-Linie (s/500 m), nur beim freien Rudern
    private(set) var paceTarget: Double?
    /// Einheit eines Trainingsplans, aus der die Fahrt gestartet wurde (wird mit dem Training gespeichert)
    private(set) var programRef: ProgramSessionRef?
    /// Stand des Trainings (aktuelle Phase, Countdown, Tor-Distanz …)
    private(set) var planStatus: PlanStatus?
    /// Strecke mit Runden: Position für Szene und Navigator bei einem Training
    private(set) var lapTrack: LapTrack?
    private(set) var phaseChangedAt: Date?
    private(set) var lapChangedAt: Date?
    /// Rennen: was Szene und HUD zeigen (Planer-Schritt, 10/s; nil ohne Rennen), siehe `attachRace(_:)` und
    /// docs/MULTIPLAYER.md „Grosse Felder“ / „Umsetzung App“
    private(set) var raceScene: RaceSceneFrame?
    /// Verbindung zum Rennen (Server, Geister); nil = kein Rennen, dann ändert sich am Ablauf nichts
    @ObservationIgnored private(set) var race: RaceLink?
    /// Wer wie gezeigt wird (voll, vereinfacht, Impostor, nur HUD) – reine Rechnung im Kit
    @ObservationIgnored private var racePlanner: RaceScenePlanner?
    @ObservationIgnored private var raceLoop: Task<Void, Never>?
    @ObservationIgnored private var raceParticipants: [String: RaceParticipant] = [:]
    @ObservationIgnored private var raceRosterCount = -1
    @ObservationIgnored private var raceStrokeCount = 0
    /// Diagnose: erster eigener Frame gemeldet, zuletzt gemeldete Anzahl Boote
    @ObservationIgnored private var raceFirstFrameLogged = false
    @ObservationIgnored private var raceLoggedCount = -1
    /// Online-Rennen mit gemeinsamem Start: Fahrt angehalten bis zum Start (`attachRace(_:holdUntilStart:)`)
    @ObservationIgnored private var raceAwaitingStart = false
    /// Sekunden bis zum gemeinsamen Start (aufgerundet), nil = kein Countdown; für die Anzeige im Ruderbildschirm
    private(set) var raceCountdown: Int?
    private static let raceLog = Logger(subsystem: "com.falkue.RowCoach", category: "Race")

    @ObservationIgnored private let devices: DeviceManager
    @ObservationIgnored private let health: HealthService
    @ObservationIgnored private let store: WorkoutStore
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastSnapshot: RowingSnapshot?
    @ObservationIgnored private var storedItem: StoredWorkout?
    @ObservationIgnored private let checkpoints: CheckpointStore
    /// ID der laufenden Fahrt: gleich im Sicherungspunkt und im gespeicherten Training (verhindert Doppelte)
    @ObservationIgnored private var rideId = UUID()
    @ObservationIgnored private var lastCheckpointAt = Date.distantPast
    @ObservationIgnored private var planEngine: PlanEngine?
    @ObservationIgnored private var phaseMarks: [PlanPhaseMark] = []
    // Schwellentests (docs/schwelle/SPEC.md 3.2/3.5)
    /// Antworten im Talk-Test je Phasenindex (nur für die Auswertung direkt nach der Fahrt)
    private(set) var talkAnswers: [Int: TalkAnswer] = [:]
    /// Rampe: Ziel nicht mehr gehalten
    @ObservationIgnored private var rampDetector = RampFailureDetector()
    /// Stufentest: seit wann der Puls über dem Schwellenpuls + 3 liegt
    @ObservationIgnored private var hrAboveSince: Date?
    // Pulsüberwachung (docs/schwelle/SPEC.md 9): „Pulsgurt prüfen“ in jeder Fahrt, „Puls fehlt“ im Stufentest
    @ObservationIgnored private var hrSafety = HeartRateSafetyMonitor()
    /// Maximalpuls für die Plausibilitätsprüfung (nur eingetragen oder gemessen; nil = nur Sprünge prüfen)
    @ObservationIgnored private var safetyMaxHR: Int?
    /// letzter gültiger Messwert vom Pulsgurt (der Wert im Snapshot bleibt stehen, wenn der Gurt nichts mehr schickt)
    @ObservationIgnored private var lastStrapHRAt: Date?
    /// Banner „Pulsgurt prüfen“ (dezent, ohne Abbruch)
    private(set) var heartStrapCheck = false
    /// Banner „Puls fehlt“ (nur im Stufentest; die Auswertung vermerkt den Ausfall)
    private(set) var heartRateMissing = false
    /// Banner „Puls wirkt unplausibel“ (einmal je Fahrt, blendet sich nach `implausibleBannerSeconds` aus)
    private(set) var heartRateImplausibleBanner = false
    /// Puls wirkte in dieser Fahrt unplausibel (Fahrt wird markiert, `WorkoutRecord.heartRateUnreliable`)
    @ObservationIgnored private var heartRateImplausible = false
    /// in dieser Fahrt kam mindestens ein Pulswert (sonst bleibt die Markierung offen)
    @ObservationIgnored private var sawHeartRate = false
    /// Schwelle (W) und geschätzter Maximalpuls für die Plausibilitätsprüfung
    @ObservationIgnored private var safetyThresholdW: Double?
    @ObservationIgnored private var safetyEstimatedMaxHR: Int?
    nonisolated static let implausibleBannerSeconds: TimeInterval = 12
    @ObservationIgnored private var currentLap = 0

    /// Abstand der Sicherungspunkte (s)
    nonisolated static let checkpointInterval: TimeInterval = 10

    /// Sekunden ohne Schlag bis zur Pause (Einstellungen)
    nonisolated static let pauseAfterKey = "session.pauseAfter"

    init(devices: DeviceManager, health: HealthService, store: WorkoutStore, checkpoints: CheckpointStore) {
        self.devices = devices
        self.health = health
        self.store = store
        self.checkpoints = checkpoints
    }

    // MARK: Bedienung

    /// Ruderbildschirm geöffnet: neue Fahrt auf der Strecke, wartet auf den ersten Schlag.
    /// Mit `plan` führt die App durch das Training; es endet mit der letzten Phase, und ist es länger als die
    /// Strecke, geht es in weiteren Runden weiter.
    /// - Parameters:
    ///   - programRef: Einheit eines Trainingsplans (nur mit `plan`); die Fahrt zählt dann als erledigt
    ///   - paceAdjust: Tempoziele des Plans langsamer um so viele s/500 m (nach Pause oder RPE-Regel)
    func prepare(course: Course, plan: WorkoutPlan? = nil, paceTarget: Double? = nil,
                 programRef: ProgramSessionRef? = nil, paceAdjust: Double = 0) {
        stopTimer()
        endRace()
        if health.isRecording { health.discard() }
        let pauseAfter = UserDefaults.standard.double(forKey: Self.pauseAfterKey)
        self.course = course
        // Training: Die Session darf nicht am Streckenende ins Ziel gehen. Sie rechnet deshalb auf einer
        // „endlosen“ Fassung derselben Strecke (ohne Wende); Position und Runden kommen aus `lapTrack`,
        // Streckenlänge und „geschafft“ werden im gespeicherten Training korrigiert (`makeRecord`).
        let sessionCourse = plan == nil ? course : Self.endlessCourse(course)
        session = RowingSession(track: CourseTrack(course: sessionCourse), pauseAfter: pauseAfter > 0 ? pauseAfter : 6)
        self.plan = plan
        self.paceTarget = plan == nil ? paceTarget : nil
        self.programRef = plan == nil ? nil : programRef
        if let plan {
            let best2k = UserDefaults.standard.double(forKey: TrainingSettings.best2kKey)
            let base = best2k > 0 ? best2k : PaceTargets.defaultBest2k
            let adjust = programRef == nil ? 0 : max(0, paceAdjust)
            let engine = PlanEngine(plan: plan, best2k: base + 4 * adjust)
            planEngine = engine
            planStatus = engine.status
            lapTrack = LapTrack(course: course, endDistance: plan.totalDistance)
        } else {
            planEngine = nil
            planStatus = nil
            lapTrack = nil
        }
        phaseMarks = []
        talkAnswers = [:]
        rampDetector = RampFailureDetector()
        hrAboveSince = nil
        hrSafety.reset()
        planEngineStepActive = false
        let safetyProfile = ThresholdSettings.storedProfile
        safetyMaxHR = ThresholdSettings.heart(safetyProfile).maxHR
        safetyEstimatedMaxHR = ThresholdSettings.heart(safetyProfile).tanakaMaxHR(now: Date())
        // nur eine gemessene oder eingegebene Schwelle (der Standardwert kann weit danebenliegen)
        safetyThresholdW = safetyProfile?.active?.details["default"] == 1 ? nil : safetyProfile?.thresholdW
        lastStrapHRAt = nil
        heartStrapCheck = false
        heartRateMissing = false
        heartRateImplausibleBanner = false
        heartRateImplausible = false
        sawHeartRate = false
        currentLap = 0
        phaseChangedAt = nil
        lapChangedAt = nil
        record = nil
        storedItem = nil
        healthSaved = false
        healthNote = nil
        discardedTooShort = false
        lastSplit = nil
        lastSplitAt = nil
        turnReachedAt = nil
        effortPrompt = .asking
        effortNote = nil
        lastSnapshot = nil
        rideId = UUID()
        lastCheckpointAt = .distantPast
        // Ein alter Sicherungspunkt wurde beim Start schon von WorkoutRecovery übernommen (umbenannt).
        checkpoints.clear()
        phase = .active
        startTimer()
    }

    /// Vorzeitig beenden und speichern (wenn schon gerudert wurde), sonst verwerfen.
    func endAndSave() {
        guard phase == .active, var s = session else { return }
        guard s.state != .ready, s.distance > 0 else {
            cancel()
            return
        }
        s.finish(at: Date())
        session = s
        complete()
    }

    /// Dialog „Fahrt beenden“ geöffnet: Fahrt anhalten. Die Ruderzeit steht, eine laufende Fahrt geht in die Pause
    /// (auch in Apple Health); Pausenphasen eines Trainings warten.
    func hold() {
        guard phase == .active, session?.isHeld == false else { return }
        let now = Date()
        // Zeit bis hierher noch zählen
        if let snap = lastSnapshot { apply(snap, at: now) }
        guard phase == .active, var s = session else { return }
        let events = s.hold(at: now)
        session = s
        for e in events { handle(e, at: now) }
    }

    /// „Weiterrudern“: weiter mit dem nächsten Schlag.
    func resumeFromHold() {
        // vor dem gemeinsamen Start eines Online-Rennens bleibt die Fahrt angehalten (Countdown)
        guard !raceAwaitingStart else { return }
        guard phase == .active, var s = session, s.isHeld else { return }
        s.resume(at: Date())
        session = s
    }

    /// Abbrechen ohne Speichern.
    func cancel() {
        stopTimer()
        if health.isRecording { health.discard() }
        checkpoints.clear()
        session = nil
        course = nil
        record = nil
        paceTarget = nil
        clearTraining()
        endRace()
        phase = .idle
    }

    /// Zusammenfassung geschlossen.
    func close() {
        stopTimer()
        endRace()
        session = nil
        course = nil
        record = nil
        storedItem = nil
        clearTraining()
        phase = .idle
    }

    // MARK: Belastung

    /// Eigene Belastung nach der Fahrt speichern: im Training (Verlauf) und in Apple Health als `workoutEffortScore`.
    /// Erneutes Speichern ersetzt den Wert (HealthService löscht die alte Probe dieser App).
    func saveEffort(_ score: Int) {
        guard phase == .done, var updated = record, effortPrompt != .saving else { return }
        updated.setUserEffort(score)
        let rec = updated
        record = rec
        if let item = storedItem { store.updateRecord(item, rec) }
        effortPrompt = .saving
        effortNote = nil
        let log = Logger(subsystem: "com.falkue.RowCoach", category: "Session")
        Task {
            if healthSaved {
                let result = await health.writeEffort(for: rec)
                effortNote = result.note
                log.info("Belastung \(score, privacy: .public) gespeichert: \(result.logText, privacy: .public)")
            } else {
                // Kein zweiter Health-Hinweis: dass das Training nicht in Health ist, steht schon oben
                effortNote = nil
                log.info("Belastung \(score, privacy: .public) nur im Verlauf gespeichert (Training nicht in Health)")
            }
            effortPrompt = .saved
        }
    }

    /// Abfrage überspringen: keine eigene Einschätzung (die Einschätzung der App bleibt).
    func skipEffort() {
        guard effortPrompt == .asking else { return }
        effortPrompt = .skipped
    }

    /// Nach „Überspringen“ oder „Speichern“ die Auswahl wieder zeigen
    func reopenEffort() {
        guard effortPrompt == .skipped || effortPrompt == .saved else { return }
        effortPrompt = .asking
    }

    private func clearTraining() {
        plan = nil
        planEngine = nil
        planStatus = nil
        lapTrack = nil
        phaseMarks = []
    }

    /// Dieselbe Strecke ohne Wende und mit sehr grosser Länge: Die Session zählt nur Distanz und Zeit.
    private static func endlessCourse(_ c: Course) -> Course {
        var e = c
        e.turns = 0
        e.oneWayM = 1_000_000
        e.totalM = 1_000_000
        return e
    }

    // MARK: Rennen

    /// Rennen an die vorbereitete Fahrt hängen (nach `prepare`). Der Link ist schon verbunden oder wird hier verbunden;
    /// Fehler beim Verbinden lassen die Fahrt ohne Rennen weiterlaufen.
    /// - Parameter holdUntilStart: Online-Rennen mit gemeinsamem Start: bis zum Start angehalten (Countdown), was
    ///   davor gerudert wird, zählt nicht; danach zählt die Rennzeit ab dem Start (wer später anfängt, verliert Zeit)
    func attachRace(_ link: RaceLink, holdUntilStart: Bool = false) {
        endRace()
        race = link
        // Renndistanz kürzer als die Strecke: Ziel der Fahrt dort (HUD „Bis zum Ziel“, Fortschritt, Zieleinlauf,
        // Zusammenfassung „Ziel erreicht“). Nur vor dem ersten Schlag; Training (Plan) bleibt unverändert.
        if plan == nil, case .distance(let m) = link.race.target, var s = session, s.state == .ready {
            s.setFinishDistance(m)
            session = s
        }
        if holdUntilStart, link.race.scheduledStart != nil {
            hold()
            raceAwaitingStart = true
            raceCountdown = nil
        }
        raceStrokeCount = 0
        raceFirstFrameLogged = false
        raceLoggedCount = -1
        Self.raceLog.info("Rennen \(link.race.id, privacy: .public): angehängt, \(link.transports.count, privacy: .public) Transport(e), verbunden: \(link.connected, privacy: .public)")
        racePlanner = Self.makePlanner(race: link.race, course: course)
        raceParticipants = [:]
        raceRosterCount = -1
        // Planer und Anzeige 10-mal pro Sekunde (nicht bei jedem empfangenen Frame: bei 300 Booten wären das
        // Dutzende Neuzeichnungen pro Sekunde)
        link.onChange = nil
        raceLoop = Task { [weak self] in
            while !Task.isCancelled {
                self?.stepRaceCountdown(at: Date())
                self?.refreshRaceStates(at: Date())
                do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
            }
        }
        guard !link.connected else { return }
        Task { [weak self] in
            do {
                try await link.connect()
                let names = link.coordinator.roster.map(\.displayName).joined(separator: ", ")
                Self.raceLog.info("Rennen verbunden, Teilnehmende: \(names, privacy: .public)")
            } catch {
                Self.raceLog.error("Rennen verbinden fehlgeschlagen: \(error.localizedDescription, privacy: .public)")
                if self?.race === link { self?.endRace() }
            }
        }
    }

    /// Countdown bis zum gemeinsamen Start (Serverzeit über `RaceClock`); bei 0 geht die Fahrt los
    private func stepRaceCountdown(at date: Date) {
        guard raceAwaitingStart, let link = race, let start = link.race.scheduledStart else { return }
        let left = link.coordinator.clock.countdown(to: start, local: date.timeIntervalSince1970)
        if left <= 0 {
            raceAwaitingStart = false
            raceCountdown = nil
            resumeFromHold()
            Self.raceLog.info("Rennen \(link.race.id, privacy: .public): Start (Serverzeit)")
        } else {
            let secs = Int(left.rounded(.up))
            if secs != raceCountdown { raceCountdown = secs }
        }
    }

    /// Rennen beenden (Verbindung trennen, Boote entfernen)
    func endRace() {
        raceAwaitingStart = false
        raceCountdown = nil
        guard let link = race else { return }
        // Verbindung trennen heisst nicht „Rennen vorbei“: vor dem Start bzw. ohne Zieleinlauf ist ein
        // Wiedereinstieg (Warteraum) möglich
        let now = Date().timeIntervalSince1970
        if link.coordinator.myLast?.finished == true {
            Self.raceLog.info("Rennen \(link.race.id, privacy: .public): im Ziel, Verbindung getrennt")
        } else if let left = link.race.scheduledStart.map({ link.coordinator.clock.countdown(to: $0, local: now) }), left > 0 {
            Self.raceLog.info("Rennen \(link.race.id, privacy: .public): Fahrt vor dem Start geschlossen (\(Int(left), privacy: .public) s bis zum Start), Wiedereinstieg im Warteraum möglich")
        } else if link.race.scheduledStart != nil {
            Self.raceLog.info("Rennen \(link.race.id, privacy: .public): verlassen ohne Zieleinlauf, Wiedereinstieg möglich")
        } else {
            Self.raceLog.info("Rennen \(link.race.id, privacy: .public): beendet")
        }
        race = nil
        raceScene = nil
        racePlanner = nil
        raceLoop?.cancel()
        raceLoop = nil
        link.onChange = nil
        Task { await link.disconnect() }
    }

    /// Rennzeit: gemeinsamer Start des Rennens, sonst die Zeit seit dem ersten eigenen Schlag
    private func raceTime(_ s: RowingSession, at date: Date) -> TimeInterval? {
        if let t = race?.coordinator.raceTime(local: date.timeIntervalSince1970) { return t }
        return s.state == .ready ? nil : s.totalTime(at: date)
    }

    private func feedRace(_ s: RowingSession, snap: RowingSnapshot, at date: Date) {
        guard let link = race, let t = raceTime(s, at: date) else { return }
        if !raceFirstFrameLogged {
            raceFirstFrameLogged = true
            Self.raceLog.info("Rennen: erster eigener Stand, Rennzeit \(t, format: .fixed(precision: 1), privacy: .public) s, \(Int(s.distance), privacy: .public) m, verbunden: \(link.connected, privacy: .public)")
        }
        let stroke = s.strokeCount > raceStrokeCount
        raceStrokeCount = s.strokeCount
        link.update(raceTime: t, distance: s.distance, pace: s.state == .rowing ? snap.pace : 0,
                    strokeRate: s.state == .rowing ? snap.strokeRate : 0, heartRate: snap.heartRate,
                    finished: s.isFinished || (planStatus?.finished ?? false), stroke: stroke)
        refreshRaceStates(at: date)
    }

    /// Planer für dieses Rennen: Budget nach Gerät, sichtbare Bahnen nach Strecke, Ziel für Zielzone und Dichteleiste
    private static func makePlanner(race: Race, course: Course?) -> RaceScenePlanner {
        var config = RaceScenePlanner.Config(budget: RaceDeviceProfile.budget,
                                             lanes: course.map { RaceVisualLanes.forCourse($0) } ?? RaceVisualLanes())
        if case .distance(let m) = race.target {
            config.finishDistance = m
            config.courseLength = m
        }
        raceLog.info("Rennen: Planer für \(RaceDeviceProfile.machine, privacy: .public), Budget voll \(config.budget.full, privacy: .public) / vereinfacht \(config.budget.lite, privacy: .public) / Silhouetten \(config.budget.impostors, privacy: .public), \(config.lanes.right, privacy: .public) Bahnen rechts")
        return RaceScenePlanner(config: config)
    }

    /// Gemessene Bildrate der Szene (etwa jede Sekunde) an den Planer: unter 50 fps zeigt er weniger Boote
    func reportSceneFrameRate(_ fps: Double) {
        racePlanner?.reportFrameRate(fps, now: ProcessInfo.processInfo.systemUptime)
    }

    private func refreshRaceStates(at date: Date) {
        guard let link = race, let s = session, var planner = racePlanner else { return }
        let t = raceTime(s, at: date) ?? 0
        let speed = s.state == .rowing ? s.snapshot.speed : 0
        let roster = link.coordinator.roster
        if roster.count != raceRosterCount {
            raceRosterCount = roster.count
            raceParticipants = Dictionary(roster.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        }
        let members = link.members(raceTime: t, myDistance: s.distance, mySpeed: speed)
        let mine = link.coordinator.myLast
        let me = RaceSelf(id: link.me.id, distance: s.distance, speed: speed, finished: mine?.finished ?? false,
                          finishTime: mine?.finishTime)
        let plan = planner.plan(members: members, me: me,
                                now: ProcessInfo.processInfo.systemUptime)
        racePlanner = planner
        if plan.interestChanged { link.setInterest(plan.interest) }
        var length: Double?
        if case .distance(let m) = link.race.target { length = m }
        raceScene = RaceSceneFrame(items: plan.items, clusters: plan.clusters, summary: plan.summary,
                                   participants: raceParticipants, myDistance: s.distance, raceLength: length)
        let shown = plan.items.count
        if shown != raceLoggedCount {
            raceLoggedCount = shown
            let full = plan.items.filter { $0.tier == .full }.count, lite = plan.items.filter { $0.tier == .lite }.count
            let pack = plan.clusters.count
            Self.raceLog.info("Rennen: \(members.count, privacy: .public) bekannt, gezeigt voll \(full, privacy: .public), vereinfacht \(lite, privacy: .public), Silhouetten \(shown - full - lite, privacy: .public) + Pulk-Gruppen \(pack, privacy: .public), Platz \(plan.summary.place, privacy: .public)/\(plan.summary.total, privacy: .public), Frames von \(link.coordinator.trackers.count, privacy: .public)")
        }
    }

    // MARK: Eingang (vom DeviceManager, Hauptthread)

    func handlePM5(_ message: PM5Message, at date: Date) {
        handleRowerUpdate(at: date)
    }

    /// Neuer Stand des Rudergeräts in `devices.snapshot` (PM5-Nachricht oder FTMS-Rower-Data).
    func handleRowerUpdate(at date: Date) {
        let snap = devices.snapshot
        guard phase == .active, session != nil else {
            // Keine Fahrt: Diagnose-Aufzeichnung aus der alten Live-Ansicht (absolute PM5-Werte).
            // Während des Speicherns nichts mehr an Health geben.
            if phase == .idle { health.record(snapshot: snap, at: date) }
            return
        }
        lastSnapshot = snap
        apply(snap, at: date)
    }

    func handleHeartRate(_ m: HeartRateMeasurement, at date: Date) {
        health.record(heartRate: m, at: date)
        if m.bpm > 0, m.sensorContact != false { lastStrapHRAt = date }
        guard phase == .active, var s = session, !m.rrIntervals.isEmpty else { return }
        s.record(rrIntervals: m.rrIntervals)
        session = s
    }

    // MARK: intern

    private func apply(_ snap: RowingSnapshot, at date: Date) {
        guard var s = session, !s.isFinished, !s.isHeld else { return }
        var events = s.update(snap, at: date)
        // Training: Phasen weiterführen; nach der letzten Phase ist die Fahrt zu Ende
        if stepTraining(s, snap: snap, at: date), !s.isFinished {
            events += s.finish(at: date)
        }
        session = s
        if s.state != .ready {
            health.record(snapshot: relativeSnapshot(s, snap), at: date)
        }
        for e in events { handle(e, at: date) }
        if s.state != .ready { checkHeartRate(snap, at: date) }
        feedRace(s, snap: snap, at: date)
        if phase == .active, date.timeIntervalSince(lastCheckpointAt) >= Self.checkpointInterval {
            writeCheckpoint(at: date)
        }
    }

    /// Füttert den Trainingsablauf mit dem Stand der Fahrt. Gibt true zurück, wenn das Training gerade fertig ist.
    private func stepTraining(_ s: RowingSession, snap: RowingSnapshot, at date: Date) -> Bool {
        guard var engine = planEngine, s.state != .ready else { return false }
        let wasFinished = engine.finished
        // Marken in Uhrzeit (wie die Zeitreihe); die Trainingsuhr ohne die Zeit, in der die Fahrt angehalten war
        let elapsed = s.totalTime(at: date)
        if phaseMarks.isEmpty { phaseMarks = [PlanPhaseMark(index: 0, startTime: 0, startDistance: 0)] }
        let before = engine.boundaries.count
        let status = engine.update(activeTime: s.activeTime, elapsedTime: s.trainingTime(at: date), distance: s.distance,
                                   speed: s.state == .rowing ? snap.speed : 0)
        planEngine = engine
        planStatus = status
        markBoundaries(engine, before: before, elapsed: elapsed, at: date)
        if checkTestEnd(engine, snap: snap, at: date) { endTestPart() }
        planEngineStepActive = planEngine.map { !$0.finished && $0.status.phase?.testRole == "step" } ?? false
        if let lt = lapTrack {
            let lap = Laps.split(distance: s.distance, lapLength: lt.lapLength).lap
            if lap > currentLap {
                currentLap = lap
                lapChangedAt = date
            }
        }
        return status.finished && !wasFinished
    }

    private func markBoundaries(_ engine: PlanEngine, before: Int, elapsed: Double, at date: Date) {
        guard engine.boundaries.count > before else { return }
        phaseChangedAt = date
        for b in engine.boundaries[before...] where b.index + 1 < engine.phases.count {
            phaseMarks.append(PlanPhaseMark(index: b.index + 1, startTime: elapsed, startDistance: b.endDistance))
        }
    }

    // MARK: Schwellentests

    /// Rampe nicht mehr gehalten (gleitende 15-s-Leistung < 90 % des Ziels über 15 s, ab Stufe 4) bzw. im Stufentest
    /// Puls ≥ Schwellenpuls + 3 über 30 s → Testteil beenden
    private func checkTestEnd(_ engine: PlanEngine, snap: RowingSnapshot, at date: Date) -> Bool {
        guard !engine.finished, let phase = engine.status.phase, let plan else { return false }
        if phase.endOnFailure == true, let pct = phase.powerPctRange {
            let t = ThresholdMath.threshold(fromBest2k: engine.best2k, b: ThresholdMath.activeExponent)
            let target = t * (pct.lowerBound + pct.upperBound) / 200
            let step = plan.workNumber(at: engine.index) ?? 1
            let elapsed = session.map { $0.totalTime(at: date) } ?? 0
            return rampDetector.update(time: elapsed, power: Double(snap.power), target: target, step: step,
                                       strokeRate: Double(snap.strokeRate))
        }
        if phase.testRole == "step", let hr = snap.heartRate, hr > 0 {
            let heart = ThresholdSettings.heart(ThresholdSettings.storedProfile)
            let rest = Double(heart.restHR ?? 55)
            let hrT = heart.currentLTHR(now: date).map(Double.init)
                ?? rest + 0.85 * (Double(heart.maxHR ?? heart.tanakaMaxHR(now: date) ?? 185) - rest)
            if Double(hr) >= hrT + 3 {
                if hrAboveSince == nil { hrAboveSince = date }
                return date.timeIntervalSince(hrAboveSince!) >= 30
            }
            hrAboveSince = nil
        }
        return false
    }

    /// Stufe eines Stufentests läuft (für „Puls fehlt“)
    @ObservationIgnored private var planEngineStepActive = false

    /// Pulsüberwachung je Takt: frischer Messwert (Gurt höchstens 3 s alt), Banner nur bei Änderung setzen
    private func checkHeartRate(_ snap: RowingSnapshot, at date: Date) {
        var bpm = snap.heartRate.flatMap { $0 > 0 ? $0 : nil }
        if snap.heartRateSource == .strap, !(lastStrapHRAt.map { date.timeIntervalSince($0) <= 3 } ?? false) { bpm = nil }
        if bpm != nil { sawHeartRate = true }
        let rowing = session?.state == .rowing
        hrSafety.update(time: date.timeIntervalSinceReferenceDate, heartRate: bpm, maxHR: safetyMaxHR,
                        watchMissing: planEngineStepActive, strokeRate: rowing ? snap.strokeRate : nil,
                        power: rowing ? snap.power : nil, thresholdW: safetyThresholdW,
                        estimatedMaxHR: safetyEstimatedMaxHR)
        if let finding = hrSafety.implausible, !heartRateImplausible {
            // einmal je Fahrt: dezentes Banner, Fahrt markieren (Medizin-Review Nr. 5)
            heartRateImplausible = true
            heartRateImplausibleBanner = true
            Self.safetyLog.info("Puls unplausibel: \(finding.rawValue, privacy: .public)")
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(Self.implausibleBannerSeconds))
                self?.heartRateImplausibleBanner = false
            }
        }
        if hrSafety.strapCheck != heartStrapCheck {
            heartStrapCheck = hrSafety.strapCheck
            let shown = bpm ?? 0
            if heartStrapCheck { Self.safetyLog.info("Pulsgurt prüfen: Puls \(shown, privacy: .public) unplausibel") }
        }
        if hrSafety.heartRateMissing != heartRateMissing {
            heartRateMissing = hrSafety.heartRateMissing
            let gaps = hrSafety.gapCount
            if heartRateMissing { Self.safetyLog.info("Puls fehlt im Stufentest (Ausfall \(gaps, privacy: .public))") }
        }
    }

    private static let safetyLog = Logger(subsystem: "com.falkue.RowCoach", category: "Threshold")
    private static let sessionLog = Logger(subsystem: "com.falkue.RowCoach", category: "Session")

    /// Pulswert im Snapshot frisch? Vom Gurt höchstens 3 s alt; vom PM5 gilt der Wert des Snapshots.
    /// Der Sprachcoach bekommt sonst keinen Puls (der Wert im Snapshot bleibt stehen, wenn der Gurt nichts schickt).
    func heartRateIsFresh(_ snap: RowingSnapshot, at date: Date = Date()) -> Bool {
        guard let hr = snap.heartRate, hr > 0 else { return false }
        if snap.heartRateSource == .strap { return lastStrapHRAt.map { date.timeIntervalSince($0) <= 3 } ?? false }
        return true
    }

    /// Läuft gerade ein Testteil, der vorzeitig enden darf (Rampe, Stufen)?
    var canEndTestPart: Bool {
        guard let p = planStatus?.phase, planStatus?.finished == false else { return false }
        return p.endOnFailure == true || p.testRole == "step" || p.testRole == "ramp"
    }

    /// „Ich kann nicht mehr“ (Rampe) bzw. „zu anstrengend“ (Stufentest): weiter mit dem Ausrudern
    func endTestPart() {
        guard var engine = planEngine, let s = session else { return }
        let before = engine.boundaries.count
        guard engine.endTestPart() else { return }
        planEngine = engine
        planStatus = engine.status
        markBoundaries(engine, before: before, elapsed: s.totalTime(at: Date()), at: Date())
        hrAboveSince = nil
    }

    /// Laufende Phase überspringen bzw. direkt zum Ausrudern (Falk 29.11.2026: Intervall nicht geschafft, leichter weiter)
    var canSkipPhase: Bool { planEngine?.canSkipPhase ?? false }
    var canSkipToCooldown: Bool { planEngine?.canSkipToCooldown ?? false }

    func skipPhase() { skip { $0.skipPhase() } }
    func skipToCooldown() { skip { $0.skipToCooldown() } }

    private func skip(_ action: (inout PlanEngine) -> Bool) {
        guard var engine = planEngine, let s = session else { return }
        let before = engine.boundaries.count
        guard action(&engine) else { return }
        planEngine = engine
        planStatus = engine.status
        markBoundaries(engine, before: before, elapsed: s.totalTime(at: Date()), at: Date())
        Self.sessionLog.info("Training: Phase übersprungen, weiter mit Phase \(engine.index + 1, privacy: .public)")
    }

    /// Antwort im Talk-Test für die aktuelle (bzw. gerade beendete) Stufe
    func answerTalkTest(_ a: TalkAnswer) {
        guard let st = planStatus, let plan else { return }
        var idx = st.phaseIndex
        // nach dem Stufenwechsel gilt die Antwort noch der vorigen Stufe
        if let changed = phaseChangedAt, Date().timeIntervalSince(changed) < 20, idx > 0,
           plan.phases[idx - 1].testRole == "step" { idx -= 1 }
        talkAnswers[idx] = a
    }

    /// Talk-Test gerade fällig (letzte 40 s einer Stufe ab Stufe 2 bis 20 s nach dem Wechsel)
    var talkTestDue: Bool {
        guard let st = planStatus, let plan, !st.finished else { return false }
        func isStep(_ i: Int) -> Bool { plan.phases.indices.contains(i) && plan.phases[i].testRole == "step"
            && (plan.workNumber(at: i) ?? 0) >= 2 }
        if isStep(st.phaseIndex), let secs = st.secondsToChange, secs <= 40, talkAnswers[st.phaseIndex] == nil { return true }
        if let changed = phaseChangedAt, Date().timeIntervalSince(changed) < 20, isStep(st.phaseIndex - 1),
           talkAnswers[st.phaseIndex - 1] == nil { return true }
        return false
    }

    /// Training aus der Session; bei einem Trainingsprogramm mit Programm, Werten je Phase und echter Streckenlänge.
    private func makeRecord(_ s: RowingSession, now: Date) -> WorkoutRecord {
        var rec = s.makeRecord(id: rideId, device: deviceInfo(), zones: currentZones(), appVersion: appVersion(),
                               workoutPlanId: plan?.id, now: now)
        rec.header.paceTarget = paceTarget
        rec.header.raceId = race?.race.id
        // Puls geprüft: true = unplausibel (Kennzahlen nach Puls unsicher), false = unauffällig, nil = kein Puls
        rec.heartRateUnreliable = heartRateImplausible ? true : (sawHeartRate ? false : nil)
        // aktive Energie mit dem heutigen Körpergewicht festhalten (Zusammenfassung und Apple Health; docs/KALORIEN.md)
        if rec.summary.averagePower > 0 {
            rec.summary.activeCalories = Int(RowingEnergy.breakdown(averageWatts: Double(rec.summary.averagePower),
                                                                    seconds: rec.summary.activeDuration,
                                                                    bodyMassKg: ProfileState.bodyMassKg).active.rounded())
        }
        if let plan {
            rec.header.workoutPlanName = plan.name
            rec.header.trainingProgram = programRef
            // echte Streckenlänge (Einweg mit Wende: eine Richtung; die Runde dort ist hin und zurück)
            rec.header.courseLength = course.map { CourseTrack(course: $0).totalLength } ?? lapTrack?.lapLength
            let finished = planStatus?.finished ?? false
            rec.summary.completedCourse = finished
            rec.planPhases = PlanPhaseResult.compute(plan: plan, marks: phaseMarks, samples: rec.samples,
                                                     endTime: s.totalTime(at: now), endDistance: s.distance,
                                                     planFinished: finished, skipped: planEngine?.skipped ?? [])
        }
        return rec
    }

    /// Sicherungspunkt sofort schreiben (z. B. wenn die App in den Hintergrund geht).
    func writeCheckpointNow() {
        writeCheckpoint(at: Date())
    }

    /// Aktuellen Stand als Training in die Sicherungsdatei schreiben (Kodieren und Schreiben im Hintergrund).
    /// Eine Kopie der Session wird beendet, damit der angefangene Split mit drin ist; die laufende Fahrt bleibt unberührt.
    private func writeCheckpoint(at date: Date) {
        guard phase == .active, let s = session, s.state == .rowing || s.state == .paused else { return }
        // Simulator- und Demofahrten werden nach einem Abbruch nicht wiederhergestellt
        guard !devices.simulatorActive else { return }
        var copy = s
        copy.finish(at: date)
        let rec = makeRecord(copy, now: date)
        checkpoints.save(WorkoutCheckpoint(record: rec, savedAt: date, healthRecording: health.isRecording))
        lastCheckpointAt = date
    }

    /// Werte relativ zum Start der Session für Apple Health (Distanz und Kalorien ab 0).
    private func relativeSnapshot(_ s: RowingSession, _ snap: RowingSnapshot) -> RowingSnapshot {
        var r = snap
        r.distance = s.distance
        r.calories = s.calories
        r.strokeCount = s.strokeCount
        r.elapsedTime = s.activeTime
        r.averagePower = s.averagePower
        r.averagePace = s.averagePace
        return r
    }

    private func handle(_ e: RowingEvent, at date: Date) {
        switch e {
        case .started:
            startHealth()
        case .paused:
            health.pause()
            writeCheckpoint(at: date)
        case .resumed:
            health.resume()
        case .turnReached:
            turnReachedAt = date
        case .splitCompleted(let split):
            lastSplit = split
            lastSplitAt = date
        case .finished:
            complete()
        }
    }

    private func startHealth() {
        // Simulator- und Demofahrten gehen nie nach Apple Health
        guard !devices.simulatorActive else {
            Logger(subsystem: "com.falkue.RowCoach", category: "Session").info("Simulatorfahrt: keine Apple-Health-Aufzeichnung")
            return
        }
        guard health.status == .authorized else {
            healthNote = health.status == .unavailable
                ? String(localized: "Apple Health ist auf diesem Gerät nicht verfügbar.")
                : String(localized: "Apple Health ist nicht verbunden (Einstellungen).")
            return
        }
        let title = course?.title
        Task { await health.start(courseName: title) }
    }

    /// Ziel erreicht oder von Hand beendet: Training bauen, speichern, Health abschliessen.
    private func complete() {
        guard phase == .active, let s = session else { return }
        stopTimer()
        phase = .saving
        var built = makeRecord(s, now: Date())
        // Kurzfahrten (unter 100 m oder 1 min) nicht speichern: weder Verlauf noch Apple Health
        guard RideSaveRule.shouldKeep(built.summary) else {
            if health.isRecording { health.discard() }
            checkpoints.clear()
            record = built
            storedItem = nil
            healthSaved = false
            discardedTooShort = true
            effortPrompt = .skipped
            Logger(subsystem: "com.falkue.RowCoach", category: "Session").info(
                "Fahrt zu kurz, nicht gespeichert: \(Int(built.summary.distance), privacy: .public) m, \(Int(built.summary.activeDuration), privacy: .public) s")
            phase = .done
            return
        }
        // Einschätzung der Belastung durch die App (Vorschlag in der Zusammenfassung, geschätzte Belastung in Health)
        built.ensureEffortEstimate(maxHR: currentZones().maxHR, best2k: TrainingSettings.best2k, plan: plan)
        let rec = built
        record = rec
        let item = store.save(rec)
        storedItem = item
        // Sicherungspunkt nur löschen, wenn der Verlauf das Training sicher hat; sonst übernimmt ihn der nächste Start.
        if store.lastError == nil {
            checkpoints.clear()
        } else {
            Logger(subsystem: "com.falkue.RowCoach", category: "Session").error(
                "Verlauf speichern fehlgeschlagen, Sicherungspunkt bleibt: \(self.store.lastError ?? "-", privacy: .public)")
            // Endstand sichern und gleich beiseitelegen, damit die nächste Fahrt ihn nicht überschreibt
            checkpoints.save(WorkoutCheckpoint(record: rec, savedAt: Date(), healthRecording: health.isRecording))
            _ = checkpoints.claimPending()
        }
        Task {
            var saved = false
            // Mit dem Training geht die Strecke als Route mit (wenn freigegeben und die Strecke verortet ist)
            if health.isRecording { saved = await health.finish(route: rec, course: course) }
            healthSaved = saved
            Logger(subsystem: "com.falkue.RowCoach", category: "Session").info(
                "Fahrt beendet: \(Int(rec.summary.distance), privacy: .public) m, Health gespeichert: \(saved, privacy: .public), Hinweis: \(self.healthNote ?? self.health.lastError ?? "-", privacy: .public)")
            if !saved, healthNote == nil, let e = health.lastError { healthNote = e }
            if saved, healthNote == nil, let routeNote = health.lastRouteNote { healthNote = routeNote }
            store.markSavedToHealth(item, saved)
            phase = .done
            let estimateText = rec.effort?.estimate.map { "\($0)" } ?? "-"
            let basisText = rec.effort?.basis?.title ?? "-"
            Logger(subsystem: "com.falkue.RowCoach", category: "Session").info(
                "Belastung: Einschätzung der App \(estimateText, privacy: .public) (\(basisText, privacy: .public))")
            // Testbetrieb: `-demoEffort <1-10>` zusammen mit `-demoFinishAfter` trägt die Belastung ohne Bedienung ein
            let demoEffort = UserDefaults.standard.integer(forKey: "demoEffort")
            if (1...10).contains(demoEffort), UserDefaults.standard.double(forKey: "demoFinishAfter") > 0 {
                Logger(subsystem: "com.falkue.RowCoach", category: "Session").info("Demo-Belastung \(demoEffort, privacy: .public)")
                saveEffort(demoEffort)
            }
        }
    }

    private func deviceInfo() -> WorkoutDevice {
        let snap = devices.snapshot
        return WorkoutDevice(source: devices.simulatorActive ? .simulator : .pm5,
                             pm5Name: devices.simulatorActive ? "Simulator" : devices.pm5Name,
                             heartRateSensorName: devices.simulatorActive ? "Simulator" : devices.strapName,
                             heartRateSource: snap.heartRateSource?.rawValue,
                             machineKind: devices.activeMachineKind == .ftms ? RowingMachineKind.ftms.rawValue : nil)
    }

    private func currentZones() -> HeartRateZones {
        TrainingSettings.zones
    }

    private func appVersion() -> String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    /// Takt 1 s: Pause erkennen, auch wenn der PM5 nichts Neues schickt.
    private func startTimer() {
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard phase == .active, let snap = lastSnapshot else { return }
        apply(snap, at: Date())
    }
}
