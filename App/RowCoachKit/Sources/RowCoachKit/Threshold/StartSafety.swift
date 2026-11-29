import Foundation

// MARK: - Prüfungen vor dem Start eines Programms (docs/schwelle/SPEC.md 9.1)

/// Sportmedizinische Prüfungen vor dem Start (Prüfung vom 29.11.2026, docs/trainingsplaene/UMSETZUNG.md 10):
/// - **Gesundheitsfragen** vor dem ersten maximalen Test (wie bisher) und neu vor dem ersten harten Programm
///   (Zone 4 bzw. über 100 % der Schwelle), wenn die Person Einsteiger ist oder mindestens 50 Jahre alt.
///   Die Antworten gelten 12 Monate und verfallen nach einer Trainingspause von 4 Wochen und mehr.
/// - **Tagesbefinden** vor jedem Test (kein Fieber, kein Infekt, keine Beschwerden). Bei „nein“ empfiehlt die App
///   eine lockere Einheit; starten darf man trotzdem.
/// - **Hinweis ohne Pulsgurt** vor Programmen mit puls-geführten Phasen (`hrLead`).
/// Alles ohne Blockieren, ausser der bestehenden Sperre maximaler Tests bei einem Ja ohne ärztliche Freigabe.
public enum StartSafety {
    /// Antworten der Gesundheitsfragen gelten so lange (Tage)
    public static let screenValidDays = 365
    /// Trainingspause, nach der die Gesundheitsfragen neu kommen (Tage)
    public static let pauseDays = 28
    /// ab diesem Alter Gesundheitsfragen auch vor harten Programmen
    public static let olderAge = 50
    /// unter so vielen gezählten Fahrten gilt die Person als Einsteiger (wie `HomeModel.thresholdInputs`)
    public static let beginnerRides = 12

    /// Hartes Programm: eine Belastungsphase in Pulszone 4 oder höher, über 100 % der Schwelle oder all-out.
    public static func isHard(_ plan: WorkoutPlan) -> Bool {
        plan.phases.contains { p in
            p.kind == .work && ((p.hrZone ?? 0) >= 4 || (p.powerPctMax ?? 0) > 100 || p.isAllOut)
        }
    }

    /// Test (maximal oder submaximal): vorher die Frage nach dem Tagesbefinden
    public static func isTest(_ plan: WorkoutPlan) -> Bool {
        plan.test != nil || TrainingProgramEngine.isTestPlan(plan.id)
    }

    /// Programm mit puls-geführten Phasen
    public static func isHeartRateLed(_ plan: WorkoutPlan) -> Bool {
        plan.phases.contains { $0.hrLead == true }
    }

    public static func isBeginner(countedRides: Int) -> Bool { countedRides < beginnerRides }

    /// Gesundheitsfragen vor diesem Programm nötig (noch nie beantwortet oder abgelaufen)?
    /// - Parameters:
    ///   - rideDates: Startzeiten der gezählten Fahrten (Reihenfolge egal)
    public static func needsHealthScreen(plan: WorkoutPlan, screen: HealthScreen?, isBeginner: Bool, age: Int?,
                                         rideDates: [Date], now: Date) -> Bool {
        let maximal = ThresholdRetest.isMaximalTest(plan)
        let riskGroup = isBeginner || (age ?? 0) >= olderAge
        guard maximal || (riskGroup && isHard(plan)) else { return false }
        guard let screen else { return true }
        return isExpired(screen, rideDates: rideDates, now: now)
    }

    /// Antworten älter als 12 Monate oder seit den Antworten eine Pause von mindestens 4 Wochen (auch die laufende)
    public static func isExpired(_ screen: HealthScreen, rideDates: [Date], now: Date) -> Bool {
        let day = 86_400.0
        if now.timeIntervalSince(screen.answeredAt) >= Double(screenValidDays) * day { return true }
        var last = screen.answeredAt
        for d in rideDates.sorted() where d > screen.answeredAt && d <= now {
            if d.timeIntervalSince(last) >= Double(pauseDays) * day { return true }
            last = d
        }
        return now.timeIntervalSince(last) >= Double(pauseDays) * day
    }

    /// Ein Ja ohne ärztliche Freigabe: vor harten Programmen (nicht gesperrt) eine lockere Einheit empfehlen
    public static func recommendsEasyInstead(plan: WorkoutPlan, screen: HealthScreen?) -> Bool {
        guard let screen, screen.blocksMaximalTests else { return false }
        return isHard(plan) && !ThresholdRetest.isMaximalTest(plan)
    }

    /// Vor jedem Test: Frage nach dem Tagesbefinden
    public static func needsDailyCheck(_ plan: WorkoutPlan) -> Bool { isTest(plan) }

    /// Puls-geführtes Programm ohne Pulssignal: kurzer Hinweis vor dem Start
    public static func needsStrapHint(_ plan: WorkoutPlan, heartRateAvailable: Bool) -> Bool {
        !heartRateAvailable && isHeartRateLed(plan)
    }

    /// Lockere Einheit statt des harten Programms (gleiche Strecke)
    public static let easyAlternativeId = DailySuggestion.Plans.easy30
}

// MARK: - Hitze-Variante (docs/plans-new/puls.md, Hitze-Programme)

/// „Heisser Tag? Puls-Variante wählen“: Zu einem lockeren bzw. puls-geführten Programm die Hitze-Variante
/// (`puls-hitze-*`) ähnlicher Dauer. Die App ist offline und kennt das Wetter nicht; die Option erscheint deshalb nur
/// im Sommerhalbjahr (Nordhalbkugel Mai–September, Südhalbkugel November–März).
public enum HeatVariant {
    public static let idPrefix = "puls-hitze-"
    /// grösster Unterschied der Dauer (min), wie beim Tausch in den Plänen (gen_training_plans.py)
    public static let maxDurationDifference: Double = 15
    /// Länder der Südhalbkugel (ISO 3166-1, Auswahl nach Fläche und Bevölkerung)
    public static let southernRegions: Set<String> = ["AU", "NZ", "ZA", "AR", "CL", "UY", "PY", "BO", "PE", "BR",
                                                      "NA", "BW", "ZW", "MZ", "MG", "LS", "SZ", "ZM", "MW", "AO",
                                                      "FJ", "NC", "PF"]

    /// Kommt das Programm für eine Hitze-Variante in Frage? Locker (Tag `easy`) oder puls-geführt bis „moderate“,
    /// kein Test und nicht schon selbst eine Hitze-Variante.
    public static func isCandidate(_ plan: WorkoutPlan) -> Bool {
        guard !plan.id.hasPrefix(idPrefix), !StartSafety.isTest(plan) else { return false }
        if plan.tags.contains("easy") { return true }
        return plan.tags.contains("hr-led") && plan.tags.contains("moderate")
    }

    /// Hitze-Variante mit der ähnlichsten Dauer (höchstens 15 min Unterschied), sonst nil
    public static func variant(for plan: WorkoutPlan, in plans: [WorkoutPlan], best2k: Double) -> WorkoutPlan? {
        guard isCandidate(plan) else { return nil }
        let minutes = plan.estimatedDuration(best2k: best2k) / 60
        return plans.filter { $0.id.hasPrefix(idPrefix) }
            .map { ($0, abs($0.estimatedDuration(best2k: best2k) / 60 - minutes)) }
            .filter { $0.1 <= maxDurationDifference }
            .min { $0.1 < $1.1 }?.0
    }

    /// Sommerhalbjahr: Mai–September (Nordhalbkugel bzw. Region unbekannt), November–März auf der Südhalbkugel
    public static func isSummer(_ date: Date, region: String?, calendar: Calendar = TrainingCalendar.swiss()) -> Bool {
        let month = calendar.component(.month, from: date)
        if let r = region?.uppercased(), southernRegions.contains(r) { return month >= 11 || month <= 3 }
        return (5...9).contains(month)
    }
}
