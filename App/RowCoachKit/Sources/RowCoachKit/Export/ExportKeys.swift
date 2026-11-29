import Foundation

/// Gespeicherte Werte der App (UserDefaults) aus Sicht des Datenexports: was exportiert wird und was bewusst nicht.
///
/// Einzige Liste dafür; `tools/check_export_keys.py` vergleicht sie mit allen Schlüsseln im App-Code. Wer einen neuen
/// UserDefaults-Schlüssel einführt, trägt ihn hier ein (exportiert: Feld in `ExportSettings`/`ExportProfile` und
/// `ExportBuilder.settings`; sonst in `omitted` mit Grund).
public enum ExportKeys {
    // Profil
    public static let maxHR = "profile.maxHR"
    public static let restHR = "profile.restHR"
    public static let best2k = "profile.best2k"
    public static let weightKg = "profile.weightKg"
    public static let weightAsOf = "profile.weightAsOf"
    public static let weightFromHealth = "profile.weightFromHealth"
    public static let weightHealthDate = "profile.weightHealthDate"
    public static let rower = "profile.rower"
    // Schwelle und Plan (JSON)
    public static let thresholdProfile = "threshold.profile.v1"
    public static let heartModel = "threshold.heartModel"
    public static let retestDismissed = "threshold.retestDismissed"
    public static let trainingProgram = "trainingProgram.active"
    // Training
    public static let spokenCues = "training.spokenCues"
    public static let countdownSound = "training.countdownSound"
    public static let coachStyle = "training.coachStyle"
    public static let coachFrequency = "training.coachFrequency"
    public static let pauseAfter = "session.pauseAfter"
    public static let paceLineEnabled = "paceLine.enabled"
    public static let paceLinePace = "paceLine.pace"
    // Darstellung
    public static let sun = "scene.sun"
    public static let targetsInWatts = "hud.targetsInWatts"
    public static let sceneQuality = "scene.quality"
    public static let trafficEnabled = "traffic.enabled"
    public static let trafficDensity = "traffic.density"
    public static let courseFilterCountry = "courseFilterCountry"
    public static let courseFilterShape = "courseFilterShape"
    // Kennzahlen, Verlauf
    public static let heartRateOff = "metrics.heartRateOff"
    public static let showSimulated = "history.showSimulated"
    // Motivation
    public static let weeklyGoal = "home.weeklyGoal"
    public static let goalKind = "motivation.goalKind"
    public static let goalMinutes = "motivation.goalMinutes"
    public static let goalSince = "motivation.goalSince"
    public static let goalReviewDismissed = "motivation.goalReviewDismissed"
    public static let successLines = "motivation.successLines"
    public static let milestones = "motivation.milestones"
    public static let pauses = "motivation.pauses"
    public static let intention = "motivation.intention"
    public static let reminderLog = "motivation.reminderLog"
    // Zustand der Oberfläche
    public static let onboardingDone = "onboarding.done"
    public static let profileBannerDismissed = "home.profileBannerDismissed"
    public static let doctorHintShown = "safety.testDoctorHintShown"
    public static let virtualInfoSeen = "virtualParticipantsInfoSeen"
    // Geräte (nur Art und ob gekoppelt; die Bluetooth-Kennungen gelten nur auf diesem Gerät)
    public static let devicePM5 = "device.pm5"
    public static let deviceStrap = "device.strap"
    public static let deviceKind = "device.pm5.kind"
    // Synchronisation, Einwilligung, Rennen
    public static let iCloudEnabled = "icloud.enabled"
    public static let researchConsent = "sync.researchConsent"
    public static let researchConsentAt = "sync.researchConsentAt"
    public static let onlineRacesMine = "onlineRaces.mine"

    /// Exportierte Schlüssel
    public static let exported: [String] = [
        maxHR, restHR, best2k, weightKg, weightAsOf, weightFromHealth, weightHealthDate, rower,
        thresholdProfile, heartModel, retestDismissed, trainingProgram,
        spokenCues, countdownSound, coachStyle, coachFrequency, pauseAfter, paceLineEnabled, paceLinePace,
        sun, targetsInWatts, sceneQuality, trafficEnabled, trafficDensity, courseFilterCountry, courseFilterShape,
        heartRateOff, showSimulated,
        weeklyGoal, goalKind, goalMinutes, goalSince, goalReviewDismissed, successLines, milestones, pauses, intention,
        reminderLog,
        onboardingDone, profileBannerDismissed, doctorHintShown, virtualInfoSeen,
        devicePM5, deviceStrap, deviceKind,
        iCloudEnabled, researchConsent, researchConsentAt, onlineRacesMine,
    ]

    /// Bewusst nicht exportiert (Schlüssel → Grund)
    public static let omitted: [String: String] = [
        "profile.weightSeen": "internal bookkeeping of the weight rule (last weight seen in Apple Health)",
        "sync.node": "technical sync identifier of this device",
        "sync.enabled": "technical state of the paused Firebase sync",
        "sync.accountActive": "technical state of the Firebase account",
        "sync.autoEnableAfterSignIn": "technical state of the Firebase sign-in",
        "icloud.lastAccountKey": "anonymous iCloud account key (technical)",
        "health.estimatedEffortBlocked": "technical state of the Apple Health permission",
        "health.estimatedEffortAuthPending": "technical state of the Apple Health permission",
        "courseServerURL": "developer setting (test server address)",
        // Startargumente für Tests und Screenshots (Argument-Domäne, nicht gespeichert)
        "demoCourse": "test launch argument", "demoRace": "test launch argument",
        "demoTournament": "test launch argument", "demoPlan": "test launch argument",
        "demoTraffic": "test launch argument", "demoTrafficAhead": "test launch argument",
        "demoTrafficAheadDelay": "test launch argument", "demoTrafficPlain": "test launch argument",
        "demoFinishAfter": "test launch argument", "demoPaceLine": "test launch argument",
        "demoEffort": "test launch argument", "demoLookAtSun": "test launch argument",
        "demoSun": "test launch argument", "demoThresholdCandidate": "test launch argument",
        "seedDemoHistory": "test launch argument", "clearDemoHistory": "test launch argument",
        "simulateFTMS": "test launch argument", "photoMode": "test launch argument",
        "appCheckDebug": "test launch argument", "backfillHealth": "test launch argument",
        "backfillRoutes": "test launch argument", "healthReport": "test launch argument",
        "resetVirtualInfo": "test launch argument", "raceBudget": "test launch argument",
        "sceneRebuildOnResize": "test launch argument", "sceneRenderer": "test launch argument",
        "syncSimulatedRides": "test launch argument",
        // Metadaten-Schlüssel in Apple Health (keine gespeicherten Werte der App)
        "RowCoachEffortEstimate": "Apple Health metadata key, not an app setting",
        "RowCoachWorkoutId": "Apple Health metadata key, not an app setting",
        "RowCoachCourseId": "Apple Health metadata key, not an app setting",
        "RowCoachVirtualRoute": "Apple Health metadata key, not an app setting",
    ]
}

/// Lesezugriff auf gespeicherte Werte (App: `UserDefaults.standard.object(forKey:)`, Tests: Wörterbuch). Verträgt
/// NSNumber aus UserDefaults wie Swift-Werte.
public struct ExportStoredValues {
    private let lookup: (String) -> Any?

    public init(_ lookup: @escaping (String) -> Any?) {
        self.lookup = lookup
    }

    public init(dictionary: [String: Any]) {
        self.init { dictionary[$0] }
    }

    public func has(_ key: String) -> Bool { lookup(key) != nil }

    public func int(_ key: String) -> Int? {
        switch lookup(key) {
        case let v as Int: return v
        case let v as Double where v.isFinite: return Int(v)
        case let v as NSNumber: return v.intValue
        case let v as String: return Int(v)
        default: return nil
        }
    }

    public func double(_ key: String) -> Double? {
        switch lookup(key) {
        case let v as Double: return v.isFinite ? v : nil
        case let v as Int: return Double(v)
        case let v as NSNumber: return v.doubleValue
        case let v as String: return Double(v)
        default: return nil
        }
    }

    public func bool(_ key: String) -> Bool? {
        switch lookup(key) {
        case let v as Bool: return v
        case let v as Int: return v != 0
        case let v as NSNumber: return v.boolValue
        case let v as String: return v == "1" || v.lowercased() == "true" || v.lowercased() == "yes"
        default: return nil
        }
    }

    public func string(_ key: String) -> String? {
        lookup(key) as? String
    }

    public func strings(_ key: String) -> [String]? {
        lookup(key) as? [String]
    }

    public func data(_ key: String) -> Data? {
        lookup(key) as? Data
    }

    public func dictionary(_ key: String) -> [String: Any]? {
        lookup(key) as? [String: Any]
    }

    /// Unix-Zeit (s) → Datum; 0 und fehlend → nil
    public func date(_ key: String) -> Date? {
        if let d = lookup(key) as? Date { return d }
        guard let t = double(key), t > 0 else { return nil }
        return Date(timeIntervalSince1970: t)
    }

    public func json<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let d = data(key) else { return nil }
        return try? JSONDecoder().decode(type, from: d)
    }
}
