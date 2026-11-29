import Foundation

/// Einordnung der erweiterten Kennzahlen (Faustwerte und Quellen: docs/metriken/RECHERCHE.md). Die meisten Grenzen
/// stammen aus dem Radsport bzw. Laufen (Friel, Coggan) oder der Klinik (Cole) und gelten fürs Rudern nur als
/// Analogie; die Ansicht muss das so kennzeichnen (`isAnalogy`).
public enum MetricRating: String, Codable, Sendable, CaseIterable {
    case good, moderate, notice
}

public enum MetricBands {
    // MARK: Entkopplung (Friel, TrainingPeaks; Radsport/Laufen)

    /// unter 5 % gut, 5–10 % mittel, über 10 % Hinweis; negative Werte gelten als gut
    public static func decoupling(_ percent: Double) -> MetricRating {
        if percent < 5 { return .good }
        return percent <= 10 ? .moderate : .notice
    }

    // MARK: Intensität zur Schwelle (Coggan, Radsport)

    public enum IntensityBand: String, Codable, Sendable, CaseIterable {
        /// unter 75 %
        case recovery
        /// 75–85 %
        case endurance
        /// 85–95 %
        case tempo
        /// 95–105 %
        case threshold
        /// 105–115 %
        case aboveThreshold
        /// über 115 %
        case maximal
    }

    /// `intensity` als Anteil der Schwelle (1 = Schwelle)
    public static func intensity(_ intensity: Double) -> IntensityBand {
        switch intensity {
        case ..<0.75: return .recovery
        case ..<0.85: return .endurance
        case ..<0.95: return .tempo
        case ..<1.05: return .threshold
        case ..<1.15: return .aboveThreshold
        default: return .maximal
        }
    }

    // MARK: Belastungspunkte einer Fahrt (Coggan, TrainingPeaks; Radsport)

    public enum LoadBand: String, Codable, Sendable, CaseIterable {
        /// unter 150: Erholung meist bis zum nächsten Tag
        case low
        /// 150–300: am nächsten Tag noch Restermüdung
        case medium
        /// 300–450: Restermüdung über zwei Tage
        case high
        /// über 450: mehrere Tage
        case veryHigh
    }

    public static func load(_ points: Double) -> LoadBand {
        switch points {
        case ..<150: return .low
        case ..<300: return .medium
        case ..<450: return .high
        default: return .veryHigh
        }
    }

    // MARK: Gleichmässigkeit (eigene Einordnung)

    public enum Steadiness: String, Codable, Sendable, CaseIterable {
        /// Variationskoeffizient unter 5 %
        case verySteady
        /// 5–10 %
        case steady
        /// über 10 % (Intervalle, Wechseltempo)
        case variable
    }

    public static func steadiness(coefficientOfVariation cv: Double) -> Steadiness {
        if cv < 5 { return .verySteady }
        return cv <= 10 ? .steady : .variable
    }

    // MARK: Einteilung (eigene Einordnung)

    public enum PacingBand: String, Codable, Sendable, CaseIterable {
        /// zweite Hälfte mehr als 1 % schneller
        case negative
        /// innerhalb ± 1 %
        case even
        /// zweite Hälfte mehr als 1 % langsamer
        case positive
    }

    public static func pacing(deltaPercent: Double) -> PacingBand {
        if deltaPercent < -1 { return .negative }
        return deltaPercent > 1 ? .positive : .even
    }

    // MARK: Erholungspuls (Cole et al. 1999, klinisch, nach Belastungstest)

    /// Grenze für einen auffällig kleinen Pulsabfall nach 60 s (bpm)
    public static let recoveryNoticeDrop: Double = 12

    /// Abfall ≤ 12 bpm in 60 s: Hinweis, sonst gut. Nur für Pausen im Stillstand aussagekräftig; kein Medizinwert.
    public static func recovery(drop: Double) -> MetricRating { drop <= recoveryNoticeDrop ? .notice : .good }

    // MARK: Form und Fitnessanstieg (Coggan, TrainingPeaks)

    public enum FormBand: String, Codable, Sendable, CaseIterable {
        /// Form unter −10
        case tired
        /// −10 … +10
        case neutral
        /// über +10
        case fresh
    }

    public static func form(_ form: Double) -> FormBand {
        if form < -10 { return .tired }
        return form > 10 ? .fresh : .neutral
    }

    /// Anstieg der Fitness je Woche: bis 5 gut, 5–7 mittel, über 7 Hinweis (über Wochen anhaltend = Risiko)
    public static func ramp(perWeek r: Double) -> MetricRating {
        if r <= 5 { return .good }
        return r <= 7 ? .moderate : .notice
    }

    /// true = Grenzwert stammt aus einer anderen Sportart oder der Klinik
    public static let isAnalogy = true
}
