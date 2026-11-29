import Foundation

// Datenexport „Alle Daten exportieren“ (Einstellungen → Daten, docs/EXPORT.md): das Austauschformat
// `rowcoach-export.json`, Formatversion 1.
//
// Eigene Transferobjekte statt der internen Modelle, damit interne Umbenennungen das Format nie brechen. Die Namen
// der Eigenschaften SIND die JSON-Schlüssel (keine CodingKeys): camelCase, Einheit nach dem Unterstrich
// (`distance_m`, `averagePace_s_per_500m`, `heartRate_bpm`). Fehlende optionale Felder heissen „nicht erfasst bzw.
// nicht anwendbar“. Zeitpunkte als ISO 8601 mit Zeitzonenversatz, Aufzählungen als Text.
//
// Jede Änderung hier braucht dieselbe Änderung in `ExportSchema.json` (Test `ExportTests.testSchemaDescribesEveryField`)
// und, wenn neu, einen Eintrag im Glossar der README (`ExportReadme`). Neue Felder sind abwärtsverträglich; Umbenennen
// oder Entfernen erhöht `ExportFormat.version`.

public enum ExportFormat {
    public static let name = "rowcoach-export"
    public static let version = 1
    public static let jsonFile = "rowcoach-export.json"
    public static let schemaFile = "rowcoach-export.schema.json"
    public static let readmeFile = "README.md"
    public static let overviewFile = "workouts.csv"
    public static let workoutsFolder = "workouts"
}

/// Einheiten der Feldnamen (Suffix nach dem letzten Unterstrich bzw. `_s_per_500m`)
public enum ExportUnits {
    public static let table: [String: String] = [
        "s": "seconds",
        "ms": "milliseconds",
        "m": "metres",
        "w": "watts",
        "bpm": "heart beats per minute",
        "spm": "strokes per minute (rowing stroke rate)",
        "s_per_500m": "seconds per 500 metres (rowing split / pace; 120 = 2:00.0 /500 m)",
        "m_per_s": "metres per second",
        "kcal": "kilocalories",
        "kg": "kilograms",
        "j": "joules",
        "w_per_bpm": "watts per heart beat per minute",
        "pct": "percent (0–100)",
    ]
}

// MARK: Dokument

/// Kopf und alle Abschnitte ausser `workouts` (die schreibt `ExportPackager` Fahrt für Fahrt dazu)
public struct ExportHead: Codable, Equatable, Sendable {
    public var format: String
    public var formatVersion: Int
    public var exportedAt: Date
    public var timeZone: String
    public var app: ExportApp
    public var options: ExportOptionsInfo
    public var units: [String: String]
    public var overview: ExportOverview
    public var profile: ExportProfile
    public var settings: ExportSettings
    public var threshold: ExportThreshold?
    public var trainingProgram: ExportTrainingProgram?
    public var bestEfforts: [ExportBestEffort]
    public var races: ExportRaces
    public var courses: ExportCourses
    public var omitted: [ExportOmission]
}

public struct ExportApp: Codable, Equatable, Sendable {
    public var name: String
    public var version: String
    public var build: String
    /// "basic" (App-Store-Fassung ohne Server) oder "dev" (Entwicklungsfassung mit Online-Funktionen)
    public var edition: String
    /// Sprache der App ("de", "en")
    public var language: String
    public var platform: String

    public init(name: String = "RowCoach", version: String, build: String, edition: String, language: String,
                platform: String = "iOS") {
        self.name = name
        self.version = version
        self.build = build
        self.edition = edition
        self.language = language
        self.platform = platform
    }
}

public struct ExportOptionsInfo: Codable, Equatable, Sendable {
    /// "all" oder "lastYear"
    public var period: String
    public var periodStart: Date?
    public var includesDemoAndSimulator: Bool
    public var includesSamples: Bool
    public var includesTCX: Bool
}

public struct ExportOverview: Codable, Equatable, Sendable {
    public var workoutCount: Int
    public var firstWorkoutAt: Date?
    public var lastWorkoutAt: Date?
    public var totalDistance_m: Double
    public var totalActiveDuration_s: Double
    /// Fahrten in der App, die wegen der Optionen fehlen (Zeitraum bzw. Demo/Simulator)
    public var workoutsNotExported: Int
    /// Fahrten, deren gespeicherte Daten nicht lesbar waren (beschädigt)
    public var unreadableWorkouts: Int
}

/// Was bewusst fehlt und warum
public struct ExportOmission: Codable, Equatable, Sendable {
    public var item: String
    public var reason: String
}

// MARK: Profil

public struct ExportProfile: Codable, Equatable, Sendable {
    public var maxHeartRate_bpm: Int
    /// "manual", "measured", "tanaka" oder "default" (nie eingegeben, Standard 185)
    public var maxHeartRateSource: String
    public var restHeartRate_bpm: Int
    public var restHeartRateIsDefault: Bool
    public var thresholdHeartRate_bpm: Int?
    public var thresholdHeartRateSource: String?
    public var thresholdHeartRateDate: Date?
    public var birthYear: Int?
    /// nil = nie eingegeben (die App rechnet dann mit 75 kg)
    public var bodyWeight_kg: Double?
    public var bodyWeightValidFrom: Date?
    public var bodyWeightFromAppleHealth: Bool
    public var bodyWeightAppleHealthMeasuredAt: Date?
    public var best2k_s: Double
    public var best2kIsDefault: Bool
    /// Grundtempo der Programme aus der 2000-m-Zeit
    public var best2kPace_s_per_500m: Double
    public var displayName: String
    public var nationality: String?
    public var appearance: ExportAppearance
    public var heartRateZones: ExportHeartRateZones
}

public struct ExportAppearance: Codable, Equatable, Sendable {
    public var characterId: String
    public var skinToneId: String?
    public var hairColorId: String?
    public var shirtColorId: String?
    public var hairStyle: String?
    public var build: String?
    public var heightScale: Double?
    public var shirtStyle: String?
    public var legStyle: String?
    public var beard: String?
    public var accessories: [String]?
    public var boatStyleId: String
    public var flagOnShirt: Bool
    public var flagOnBoat: Bool
}

public struct ExportHeartRateZones: Codable, Equatable, Sendable {
    /// "reserve" (Karvonen), "percentMax" (Concept2, % HFmax) oder "lthr" (% Schwellenpuls, Friel)
    public var model: String
    /// "lthr", "reserve", "percentMax" oder "estimated" (Maximalpuls geschätzt)
    public var basis: String
    /// vom Nutzer gewählt; nil = automatisch
    public var preferredModel: String?
    public var zones: [ExportZoneBound]
}

public struct ExportZoneBound: Codable, Equatable, Sendable {
    public var zone: Int
    public var lowerBound_bpm: Int
    /// nil für Zone 5
    public var upperBound_bpm: Int?
}

// MARK: Einstellungen

public struct ExportSettings: Codable, Equatable, Sendable {
    public var training: Training
    public var display: Display
    public var metrics: Metrics
    public var motivation: Motivation
    public var app: AppState
    public var devices: Devices
    public var sync: Sync
    /// Einstellungen, die ausdrücklich gespeichert sind (Pfade wie "training.coachStyle"); alle anderen Werte sind
    /// die Voreinstellung der App
    public var explicitlySet: [String]

    public struct Training: Codable, Equatable, Sendable {
        public var spokenCues: Bool
        public var countdownSound: Bool
        /// "off", "calm", "motivating", "cox"
        public var coachStyle: String
        /// "low", "normal", "high"
        public var coachFrequency: String
        public var autoPauseAfter_s: Double
        public var paceLineEnabled: Bool
        public var paceLineTarget_s_per_500m: Double?
    }

    public struct Display: Codable, Equatable, Sendable {
        public var sunPosition: String
        public var showWattsInsteadOfPace: Bool
        /// "auto", "standard", "hoch"
        public var sceneQuality: String
        public var otherBoats: Bool
        /// "low", "normal"
        public var otherBoatsDensity: String
        public var courseFilterCountry: String?
        public var courseFilterShape: String?
    }

    public struct Metrics: Codable, Equatable, Sendable {
        public var heartRateMetricsOff: Bool
        public var showSimulatorRides: Bool
    }

    public struct Motivation: Codable, Equatable, Sendable {
        /// "rides" oder "minutes"
        public var weeklyGoalKind: String
        public var weeklyGoalRides: Int
        public var weeklyGoalMinutes: Int
        public var weeklyGoalSetAt: Date?
        public var weeklyGoalReviewDismissedAt: Date?
        public var successLines: Bool
        public var milestones: Bool
        public var goalPauses: [GoalPause]
        public var rowingIntention: Intention?
        public var remindersDeliveredAt: [Date]

        public struct GoalPause: Codable, Equatable, Sendable {
            public var id: String
            public var start: Date
            public var end: Date
            /// "ill", "holiday", "other"
            public var reason: String
        }

        public struct Intention: Codable, Equatable, Sendable {
            public var weekdays: [String]
            public var hour: Int
            public var minute: Int
            /// "morning", "lunch", "afterWork", "evening", "none"
            public var cue: String
            public var obstaclePlan: Bool
            public var usePlanDays: Bool
            public var remindersOn: Bool
        }
    }

    public struct AppState: Codable, Equatable, Sendable {
        public var onboardingDone: Bool
        public var profileBannerDismissed: Bool
        public var testDoctorHintShown: Bool
        public var virtualParticipantsInfoSeen: Bool
        /// Retest-Karten der Schwelle: zuletzt geschlossen je Art
        public var thresholdRetestCardsDismissedAt: [String: Date]
    }

    public struct Devices: Codable, Equatable, Sendable {
        /// "pm5" oder FTMS-Gerätetyp
        public var rowingMachineKind: String
        public var rowingMachinePaired: Bool
        public var heartRateStrapPaired: Bool
    }

    public struct Sync: Codable, Equatable, Sendable {
        public var iCloudSyncEnabled: Bool
        public var researchConsent: Bool
        public var researchConsentAt: Date?
    }
}

// MARK: Schwelle

public struct ExportThreshold: Codable, Equatable, Sendable {
    public var active: ExportThresholdEstimate?
    /// true = Standardwert der App (nie eingegeben oder getestet)
    public var activeIsDefault: Bool
    /// 2000-m-Zeit, die der aktiven Schwelle entspricht (Spiegel in `profile.best2k_s`)
    public var equivalent2k_s: Double?
    public var exponentB: Double
    public var exponentBSource: String?
    public var rampFactor: Double
    public var rampStartAdjust: Int?
    public var preferredTest: String?
    public var lastRideProposal_w: Double?
    public var lastRideProposalAt: Date?
    public var rideProposalDeferred_w: Double?
    public var rideProposalDeferredAt: Date?
    public var estimates: [ExportThresholdEstimate]
    public var startSafety: ExportStartSafety?
}

public struct ExportThresholdEstimate: Codable, Equatable, Sendable {
    public var id: String
    /// Quelle, z. B. "manual2k", "timeTrial", "ramp"
    public var source: String
    public var date: Date
    public var threshold_w: Double
    public var thresholdPace_s_per_500m: Double
    public var uncertainty_pct: Double
    /// "active", "candidate", "rejected", "superseded"
    public var status: String
    public var testPlanId: String?
    public var workoutId: String?
    public var firstOfKind: Bool
    public var notes: [String]
    public var details: [String: Double]
}

public struct ExportStartSafety: Codable, Equatable, Sendable {
    public var answeredAt: Date
    /// Frage-Kennung → Antwort Ja (true) / Nein (false)
    public var answers: [String: Bool]
    public var anyYes: Bool
    public var medicalClearanceAt: Date?
    public var blocksMaximalTests: Bool
}

// MARK: Trainingsplan

public struct ExportTrainingProgram: Codable, Equatable, Sendable {
    public var programId: String
    public var programTitle: String?
    public var startDate: Date
    public var weekdays: [String]
    public var allowAnyDay: Bool
    /// "active", "paused", "finished"
    public var state: String
    public var pausedAt: Date?
    public var autoPaused: Bool
    public var finishedAt: Date?
    public var paceAdjustment_s_per_500m: Double
    public var forceDeloadNextWeek: Bool
    public var returnToMainPlan: Bridge?
    public var pendingReference: Reference?
    public var effortRuleTriggeredAt: [String: Date]
    public var weeks: [Week]
    public var sessions: [Session]
    public var notices: [Notice]

    public struct Bridge: Codable, Equatable, Sendable {
        public var programId: String
        public var resumeWeek: Int
    }

    public struct Reference: Codable, Equatable, Sendable {
        public var best2k_s: Double
        public var previous2k_s: Double
        public var planId: String
        public var workoutId: String?
        public var date: Date
        public var isWorse: Bool
    }

    public struct Week: Codable, Equatable, Sendable {
        public var run: Int
        public var programId: String
        public var week: Int
        public var cycle: Int
        public var start: Date
        public var end: Date
        public var extendedDays: Int
        public var repeated: Bool
        public var deload: Bool
        public var rescheduledHard: Int
        public var closed: Bool
    }

    public struct Session: Codable, Equatable, Sendable {
        public var id: String
        public var run: Int
        public var week: Int
        public var slot: Int
        public var programId: String
        public var workoutPlanId: String
        public var workoutPlanName: String?
        public var originalWorkoutPlanId: String
        public var intensity: String
        public var originalIntensity: String
        public var optional: Bool
        public var event: Bool
        public var note: String
        public var date: Date?
        public var originalDate: Date?
        /// "planned", "done", "skipped"
        public var status: String
        public var skipReason: String?
        public var workoutId: String?
        public var completedAt: Date?
        public var effort: Int?
        public var workPace_s_per_500m: Double?
        public var testEvaluated: Bool?
    }

    public struct Notice: Codable, Equatable, Sendable {
        public var id: String
        public var kind: String
        public var date: Date
        public var value: Double?
        public var week: Int?
    }
}

// MARK: Bestmarken, Rennen, Strecken

public struct ExportBestEffort: Codable, Equatable, Sendable {
    /// "500m", "2000m", "halfMarathon", "30min" …
    public var target: String
    /// "distance" (schnellste Zeit über die Distanz) oder "time" (weiteste Distanz in der Zeit)
    public var kind: String
    public var distance_m: Double
    public var time_s: Double
    public var pace_s_per_500m: Double
    public var workoutId: String
    public var date: Date
}

public struct ExportRaces: Codable, Equatable, Sendable {
    public var results: [Result]
    /// Online-Rennen, die man angelegt hat oder denen man beigetreten ist (Kennungen)
    public var myOnlineRaceIds: [String]

    public struct Result: Codable, Equatable, Sendable {
        public var raceId: String
        public var tournamentId: String?
        public var courseId: String
        public var date: Date
        /// "distance", "time" oder "plan"
        public var targetKind: String
        public var targetDistance_m: Double?
        public var targetTime_s: Double?
        public var targetPlanId: String?
        public var place: Int
        public var fieldSize: Int
        public var time_s: Double?
        public var distance_m: Double
        public var finished: Bool
    }
}

public struct ExportCourses: Codable, Equatable, Sendable {
    public var available: [Course]

    public struct Course: Codable, Equatable, Sendable {
        public var id: String
        public var title: String
        /// true = in der App mitgeliefert; false = geladen
        public var bundled: Bool
        public var version: Int?

        public init(id: String, title: String, bundled: Bool, version: Int? = nil) {
            self.id = id
            self.title = title
            self.bundled = bundled
            self.version = version
        }
    }
}

// MARK: Fahrten

public struct ExportWorkout: Codable, Equatable, Sendable {
    public var id: String
    public var start: Date
    public var end: Date
    /// Kalendertag des Starts in der Zeitzone des Exports
    public var localDate: String
    /// "real" (Rudergerät), "simulator" (Demo/Simulator ohne Rudergerät) oder "demo" (Beispieltraining)
    public var origin: String
    public var interrupted: Bool
    public var heartRateUnreliable: Bool
    /// "flaggedDuringRow", "checkedAtExport" oder "noHeartRate"
    public var heartRateCheck: String
    public var course: Course?
    public var workoutPlan: Plan?
    public var paceLineTarget_s_per_500m: Double?
    public var trainingProgramSession: ProgramSession?
    public var race: Race?
    public var device: Device
    public var appVersion: String?
    public var summary: Summary
    public var splits: [Split]
    public var phases: [Phase]
    public var effort: Effort?
    public var metrics: ExportRideMetrics?
    public var sampleCount: Int
    /// Pfad der CSV-Datei mit den Sekundenwerten im ZIP (nil ohne Sekundenwerte)
    public var samplesFile: String?
    public var tcxFile: String?
    public var rrIntervals_s: [Double]?
    public var samples: [Sample]?

    public struct Course: Codable, Equatable, Sendable {
        public var id: String?
        public var title: String?
        public var length_m: Double?
    }

    public struct Plan: Codable, Equatable, Sendable {
        public var id: String
        public var name: String?
    }

    public struct ProgramSession: Codable, Equatable, Sendable {
        public var programId: String
        public var run: Int
        public var week: Int
        public var slot: Int
    }

    public struct Race: Codable, Equatable, Sendable {
        public var raceId: String?
        public var serverId: String?
        public var raceDistance_m: Double?
    }

    public struct Device: Codable, Equatable, Sendable {
        /// "pm5" (echtes Gerät, auch FTMS) oder "simulator"
        public var source: String
        /// "pm5" oder FTMS-Gerätetyp
        public var machineKind: String?
        public var machineName: String?
        public var heartRateSensorName: String?
        /// "strap", "pm5", "machine"
        public var heartRateSource: String?
    }

    public struct Summary: Codable, Equatable, Sendable {
        public var distance_m: Double
        public var activeDuration_s: Double
        public var totalDuration_s: Double
        public var averagePace_s_per_500m: Double?
        public var averageSpeed_m_per_s: Double
        public var averageStrokeRate_spm: Double
        public var strokeCount: Int
        public var averagePower_w: Int
        public var maxPower_w: Int
        public var machineCalories_kcal: Int
        public var activeEnergy_kcal: Int
        /// "recorded" (beim Speichern mit dem damaligen Gewicht) oder "estimatedAtExport"
        public var activeEnergySource: String
        public var averageHeartRate_bpm: Int?
        public var maxHeartRate_bpm: Int?
        public var heartRateZones_s: [String: Double]?
        public var completedCourse: Bool
        public var pauseCount: Int
    }

    public struct Split: Codable, Equatable, Sendable {
        public var index: Int
        public var endDistance_m: Double
        public var length_m: Double
        public var duration_s: Double
        public var pace_s_per_500m: Double
        public var averageStrokeRate_spm: Double
        public var averagePower_w: Int
        public var averageHeartRate_bpm: Int?
    }

    public struct Phase: Codable, Equatable, Sendable {
        public var index: Int
        /// "warmup", "work", "rest", "cooldown", "other"
        public var kind: String
        public var label: String
        public var startTime_s: Double
        public var endTime_s: Double
        public var startDistance_m: Double
        public var endDistance_m: Double
        public var duration_s: Double
        public var distance_m: Double
        public var averagePace_s_per_500m: Double?
        public var averageStrokeRate_spm: Double?
        public var averageHeartRate_bpm: Int?
        public var completed: Bool
        public var skipped: Bool
    }

    public struct Effort: Codable, Equatable, Sendable {
        public var appEstimate: Int?
        /// "heartRate", "pace", "plan"
        public var appEstimateBasis: String?
        public var userRating: Int?
        public var userRatedAt: Date?
    }

    public struct Sample: Codable, Equatable, Sendable {
        public var time_s: Double
        public var distance_m: Double
        public var pace_s_per_500m: Double?
        public var power_w: Int
        public var strokeRate_spm: Int
        public var heartRate_bpm: Int?
    }
}

/// Kennzahlen je Fahrt (beim Export gerechnet wie in der App unter „Kennzahlen“)
public struct ExportRideMetrics: Codable, Equatable, Sendable {
    /// Schwelle, mit der gerechnet wurde (aktive Schwelle zum Zeitpunkt des Exports)
    public var threshold_w: Double?
    public var heartRateZoneModel: String
    public var heartRateCoverage_pct: Double
    public var weightedPower_w: Double?
    public var intensityFactor: Double?
    public var loadPoints: Double?
    public var efficiency_w_per_bpm: Double?
    public var workPerHeartbeat_j: Double?
    public var decoupling_pct: Double?
    public var variabilityIndex: Double?
    public var powerVariation_pct: Double?
    public var pacingFirstHalf_s_per_500m: Double?
    public var pacingSecondHalf_s_per_500m: Double?
    public var distancePerStroke_m: Double?
    public var workPerStroke_j: Double?
    public var heartRateRecoveryDrop_bpm: Double?
    public var intervalMeanPower_w: Double?
    public var intervalFade_pct: Double?
    public var aerobicComparable: Bool
    public var powerZones_s: [String: Double]?
    public var heartRateZones_s: [String: Double]?
    public var intensityAreas_s: [String: Double]?
    public var powerCurve: [CurvePoint]
    public var bestEfforts: [String: Double]
    /// Kennzahl → Grund, warum sie fehlt ("tooShort", "noHeartRate", "noThreshold", …)
    public var unavailable: [String: String]

    public struct CurvePoint: Codable, Equatable, Sendable {
        public var duration_s: Double
        public var power_w: Double
    }
}
