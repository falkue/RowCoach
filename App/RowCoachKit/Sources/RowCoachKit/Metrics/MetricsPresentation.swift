import Foundation

// Bausteine für die Ansichten „Kennzahlen“ (je Fahrt) und „Kennzahlen im Verlauf“ (design/metriken/v3,
// docs/design/metriken-*-review.md): Hauptaussage als Satzbaustein, Einordnung gegenüber dem eigenen Schnitt,
// Puls-Kennzahlen ausschalten, „ungefähre“ Pulszonen, Punkte je Intensitätsbereich. Reine Funktionen; die Texte
// selbst stehen in der App (übersetzbar), hier nur die Fälle und Zahlen.

// MARK: - Punkte je Intensitätsbereich

/// Belastungspunkte nach locker/mittel/hart
public struct AreaPoints: Codable, Equatable, Sendable {
    public var easy: Double
    public var moderate: Double
    public var hard: Double

    public init(easy: Double, moderate: Double, hard: Double) {
        self.easy = easy
        self.moderate = moderate
        self.hard = hard
    }

    public static let zero = AreaPoints(easy: 0, moderate: 0, hard: 0)
    public var total: Double { easy + moderate + hard }

    public static func + (a: AreaPoints, b: AreaPoints) -> AreaPoints {
        AreaPoints(easy: a.easy + b.easy, moderate: a.moderate + b.moderate, hard: a.hard + b.hard)
    }

    /// Punkte einer Fahrt nach dem Zeitanteil der Bereiche verteilt (ohne Zeit in den Bereichen: nichts)
    public static func split(_ points: Double, by areas: IntensityAreas) -> AreaPoints {
        let t = areas.totalSeconds
        guard t > 0, points > 0 else { return .zero }
        return AreaPoints(easy: points * areas.easySeconds / t, moderate: points * areas.moderateSeconds / t,
                          hard: points * areas.hardSeconds / t)
    }
}

extension IntensityAreas {
    /// Zeit nach Pulszonen 0…5: locker = unter Zone 1 bis Zone 2, mittel = Zone 3–4, hart = Zone 5 (für Einheiten,
    /// die nach Puls gesteuert werden); nil ohne Pulszeit
    public static func fromHeartRateZones(_ z: [Double]) -> IntensityAreas? {
        guard z.count >= 6, z.reduce(0, +) > 0 else { return nil }
        return IntensityAreas(easySeconds: z[0] + z[1] + z[2], moderateSeconds: z[3] + z[4], hardSeconds: z[5])
    }

    /// Anteile 0…1 locker/mittel/hart (nil ohne Zeit)
    public var shares: (easy: Double, moderate: Double, hard: Double)? {
        let t = totalSeconds
        guard t > 0 else { return nil }
        return (easySeconds / t, moderateSeconds / t, hardSeconds / t)
    }
}

// MARK: - Puls-Kennzahlen ausschalten (pulssenkende Medikamente, Medizin-Review Befund 9)

extension AdvancedMetricsResult {
    /// Dieselben Kennzahlen ohne alles, was auf dem Puls beruht (Grund `heartRateDisabled` bzw.
    /// `heartRateUnreliable`)
    public func withoutHeartRate(reason off: MetricUnavailable = .heartRateDisabled) -> AdvancedMetricsResult {
        var r = self
        r.averageHeartRate = nil
        r.heartRateCoverage = 0
        r.efficiency = .unavailable(off)
        r.workPerHeartbeat = .unavailable(off)
        r.decoupling = .unavailable(off)
        r.heartRateZoneSeconds = .unavailable(off)
        r.recovery = .unavailable(off)
        r.isAerobicComparable = false
        if case .value(var s) = r.strokes {
            s.perMinute = s.perMinute.map { p in
                var q = p
                q.heartRate = nil
                return q
            }
            r.strokes = .value(s)
        }
        if case .value(var a) = r.intervals {
            a.reps = a.reps.map { rep in
                var q = rep
                q.peakHeartRate = nil
                q.averageHeartRate = nil
                return q
            }
            r.intervals = .value(a)
        }
        return r
    }
}

extension RideMetricsDigest {
    /// Derselbe Digest ohne Puls (Leistung je Herzschlag, Puls-Drift, Pulszonen und Erholungspuls fallen weg)
    public func withoutHeartRate() -> RideMetricsDigest {
        var d = self
        d.averageHeartRate = nil
        d.heartRateCoverage = 0
        d.efficiency = nil
        d.decouplingPercent = nil
        d.decouplingWeightedPower = nil
        d.heartRateZoneSeconds = nil
        d.recoveryPassiveDrop = nil
        d.recoveryActiveDrop = nil
        return d
    }
}

// MARK: - Maximalpuls und Pulszonen

extension HeartProfile {
    /// Maximalpuls eingegeben oder gemessen (sonst Schätzung, z. B. Tanaka, Streuung etwa ± 10/min)
    public var isMaxHRKnown: Bool { maxHRSource == "manual" || maxHRSource == "measured" }
}

extension TrainingZones {
    /// Pulszonen als „ungefähr“ kennzeichnen (Medizin-Review Befund 9): Zonen nach geschätztem Maximalpuls. Zonen
    /// nach dem Schwellenpuls gelten als bestimmt.
    public static func heartZonesAreApproximate(source: HeartModelSource, heart: HeartProfile) -> Bool {
        switch source {
        case .lthr: return false
        case .estimated: return true
        case .reserve, .percentMax: return !heart.isMaxHRKnown
        }
    }
}

// MARK: - Einordnung gegenüber dem eigenen Schnitt

/// Vergleich mit den eigenen früheren Werten (nie mit Normen)
public enum PersonalComparison: String, Codable, Sendable, CaseIterable {
    case better, usual, worse
}

extension MetricBands {
    /// Unterschiede der Leistung je Herzschlag unter 5 % gelten als Rauschen (Medizin-Review Befund 5)
    public static let efficiencyNoisePercent: Double = 5

    public static func efficiencyChange(_ percent: Double) -> PersonalComparison {
        if percent >= efficiencyNoisePercent { return .better }
        return percent <= -efficiencyNoisePercent ? .worse : .usual
    }

    /// Unterschiede des Erholungspulses unter 3/min gelten als gleich (Messung, Sensorverzögerung)
    public static let recoveryNoiseBPM: Double = 3

    /// Grösserer Abfall = schneller erholt; nur gegenüber dem eigenen Schnitt, keine absolute Grenze
    public static func recoveryChange(drop: Double, mean: Double) -> PersonalComparison {
        if drop - mean >= recoveryNoiseBPM { return .better }
        return mean - drop >= recoveryNoiseBPM ? .worse : .usual
    }

    /// Leistungsabfall von der ersten zur letzten Wiederholung (Trainer-Faustwert): unter 5 % gut eingeteilt,
    /// 5–10 % mittel, darüber Hinweis; Zunahme (negativ) gilt als gut
    public static func fade(_ percent: Double) -> MetricRating {
        if percent < 5 { return .good }
        return percent <= 10 ? .moderate : .notice
    }

    /// Unterschied der Leistungskurve zum Vorjahr unter 2 % gilt als gleich
    public static let curveNoisePercent: Double = 2

    /// Richtung der Puls-Drift über die Zeit: Steigung unter 0,2 Prozentpunkten je Woche gilt als gleich
    public static func decouplingTrend(slopePerWeek s: Double) -> PersonalComparison {
        if s <= -0.2 { return .better }
        return s >= 0.2 ? .worse : .usual
    }
}

extension PowerCurve {
    /// Median der Abweichungen (%) von `current` gegenüber `previous` über die gemeinsamen Dauern; nil unter 3
    public static func changePercent(_ current: [PowerCurvePoint], versus previous: [PowerCurvePoint]) -> Double? {
        let prev = Dictionary(previous.map { ($0.duration, $0.power) }, uniquingKeysWith: { a, _ in a })
        let diffs = current.compactMap { p -> Double? in
            guard let q = prev[p.duration], q > 0 else { return nil }
            return (p.power - q) / q * 100
        }.sorted()
        guard diffs.count >= 3 else { return nil }
        let mid = diffs.count / 2
        return diffs.count % 2 == 1 ? diffs[mid] : (diffs[mid - 1] + diffs[mid]) / 2
    }
}

extension Prognosis2k {
    /// Mindestspanne der Anzeige (± 5 %): Tagesform und Modell streuen zusammen etwa so viel (Medizin-Review Runde 2,
    /// Nr. 3); die Spanne aus dem Exponenten allein ist oft enger
    public static let minimumSpread = 0.05

    public var displayFastest: Double { min(fastest, time * (1 - Self.minimumSpread)) }
    public var displaySlowest: Double { max(slowest, time * (1 + Self.minimumSpread)) }
}

// MARK: - Fahrtyp

/// Ansicht je Fahrtyp: gleichmässig (Grundlage, frei) oder Intervalle
public enum RideMetricsKind: String, Sendable {
    case steady, intervals
}

extension AdvancedMetricsResult {
    public var kind: RideMetricsKind { intervals.value != nil ? .intervals : .steady }
}

extension WorkoutPlan {
    /// Mindestens eine Phase wird nach Puls gesteuert (`hrLead`)
    public var isHeartRateLed: Bool { phases.contains { $0.hrLead == true } }

    /// Alle Belastungsphasen haben ein lockeres Ziel (Grundlage)
    public var isEasy: Bool {
        let work = phases.filter { $0.kind == .work }
        return !work.isEmpty && work.allSatisfy { $0.intensity() == .easy }
    }
}

// MARK: - Hauptaussage je Fahrt

/// Erster Satz oben in „Kennzahlen“ (die App setzt ihn aus festen, übersetzbaren Bausteinen zusammen)
public enum RideHeadline: Equatable, Sendable {
    /// Ziel locker, Intensität unter 85 % der Schwelle und Puls-Drift unter 5 %
    case easyAsPlannedSteady
    /// Puls-Drift unter 5 %
    case steady
    /// Puls-Drift 5–10 % (Wert in %)
    case slightDrift(Double)
    /// Puls-Drift über 10 % (Wert in %)
    case strongDrift(Double)
    /// ohne Puls-Drift: Einordnung nach Intensität (Anteil der Schwelle)
    case intensity(MetricBands.IntensityBand, Double)
    case noThreshold
    case tooShort
    /// Intervalle: alle Wiederholungen im Ziel (Zahl)
    case intervalsAllInTarget(Int)
    /// alle im Ziel und im Schnitt stärker als beim letzten Mal (Zahl, Watt)
    case intervalsAllInTargetStronger(Int, Double)
    /// im Ziel, gesamt mit Ziel
    case intervalsSomeInTarget(Int, Int)
    /// Intervalle ohne Ziel (Zahl, mittlere Leistung)
    case intervals(Int, Double)
}

/// Zweiter, kleinerer Satz
public enum RideHeadlineDetail: Equatable, Sendable {
    case efficiencyBetter(Double)
    case efficiencyUsual
    case efficiencyWorse(Double)
    /// mögliche Gründe einer hohen Puls-Drift (Medizin-Review Befund 6)
    case driftReasons
    case load(Double)
    /// Unterschied der mittleren Leistung zum letzten Mal derselben Einheit (W, mit Vorzeichen)
    case intervalsVersusLast(Double)
    /// Leistungsabfall über 10 %
    case fadeHigh(Double)
    /// Leistungsabfall unter 5 %
    case fadeLow(Double)
}

public struct RideHeadlineInput: Sendable {
    public var metrics: AdvancedMetricsResult
    /// Programm mit lockerem Ziel
    public var planIsEasy: Bool
    /// Abweichung der Leistung je Herzschlag vom eigenen Schnitt (%)
    public var efficiencyDeviation: Double?
    /// Wiederholungen mit Ziel bzw. davon im Ziel (grüne Ampel)
    public var repsWithTarget: Int
    public var repsInTarget: Int
    /// mittlere Leistung der Wiederholungen minus die beim letzten Mal derselben Einheit (W)
    public var intervalChangeWatts: Double?

    public init(metrics: AdvancedMetricsResult, planIsEasy: Bool = false, efficiencyDeviation: Double? = nil,
                repsWithTarget: Int = 0, repsInTarget: Int = 0, intervalChangeWatts: Double? = nil) {
        self.metrics = metrics
        self.planIsEasy = planIsEasy
        self.efficiencyDeviation = efficiencyDeviation
        self.repsWithTarget = repsWithTarget
        self.repsInTarget = repsInTarget
        self.intervalChangeWatts = intervalChangeWatts
    }
}

public enum RideHeadlines {
    /// Ab so viel W Unterschied zum letzten Mal gilt eine Intervalleinheit als stärker
    public static let strongerWatts: Double = 1

    public static func make(_ input: RideHeadlineInput) -> (headline: RideHeadline, detail: RideHeadlineDetail?) {
        let m = input.metrics
        if let iv = m.intervals.value { return intervals(iv, input: input) }
        guard m.activeSeconds >= AdvancedMetrics.minWeightedSeconds else { return (.tooShort, nil) }
        var detail: RideHeadlineDetail?
        let headline: RideHeadline
        if let d = m.decoupling.value {
            switch MetricBands.decoupling(d.percent) {
            case .good:
                headline = input.planIsEasy && (m.intensity.value ?? 1) < AdvancedMetrics.maxAerobicIntensity
                    ? .easyAsPlannedSteady : .steady
            case .moderate:
                headline = .slightDrift(d.percent)
            case .notice:
                headline = .strongDrift(d.percent)
                detail = .driftReasons
            }
        } else if let i = m.intensity.value {
            headline = .intensity(MetricBands.intensity(i), i)
        } else if m.intensity.reason == .noThreshold {
            headline = .noThreshold
        } else {
            headline = .tooShort
        }
        if detail == nil {
            if let e = input.efficiencyDeviation {
                switch MetricBands.efficiencyChange(e) {
                case .better: detail = .efficiencyBetter(e)
                case .usual: detail = .efficiencyUsual
                case .worse: detail = .efficiencyWorse(e)
                }
            } else if let l = m.loadPoints.value {
                detail = .load(l)
            }
        }
        return (headline, detail)
    }

    static func intervals(_ iv: IntervalAnalysis, input: RideHeadlineInput)
        -> (headline: RideHeadline, detail: RideHeadlineDetail?) {
        let n = iv.reps.count
        var usedChange = false
        let headline: RideHeadline
        if input.repsWithTarget > 0 {
            if input.repsInTarget >= input.repsWithTarget {
                if let c = input.intervalChangeWatts, c >= strongerWatts {
                    headline = .intervalsAllInTargetStronger(n, c)
                    usedChange = true
                } else {
                    headline = .intervalsAllInTarget(n)
                }
            } else {
                headline = .intervalsSomeInTarget(input.repsInTarget, input.repsWithTarget)
            }
        } else {
            headline = .intervals(n, iv.meanPower)
        }
        if let f = iv.fadePercent, MetricBands.fade(f) == .notice { return (headline, .fadeHigh(f)) }
        if !usedChange, let c = input.intervalChangeWatts { return (headline, .intervalsVersusLast(c)) }
        if let f = iv.fadePercent, MetricBands.fade(f) == .good { return (headline, .fadeLow(f)) }
        return (headline, input.metrics.loadPoints.value.map { .load($0) })
    }
}

// MARK: - Hauptaussage im Verlauf

public enum TrendHeadline: Equatable, Sendable {
    /// beste Leistung (Median über die Dauern) über dem Vorjahr (%)
    case stronger(Double)
    case weaker(Double)
    case sameAsLastYear
    /// Leistung je Herzschlag in der Grundlage gestiegen (%; erst ab 6 Fahrten)
    case moreEfficient(Double)
    case lessEfficient(Double)
    /// nur die Zahl der Fahrten
    case rides(Int)
    case noRides
}

extension MetricsTrendResult {
    /// Abweichung der Leistungskurve vom Vorjahr (%); nil ohne genug gemeinsame Dauern
    public var powerCurveChangePercent: Double? {
        PowerCurve.changePercent(bests.powerCurve, versus: previousYearPowerCurve)
    }

    public var headline: TrendHeadline {
        guard rides > 0 else { return .noRides }
        let curve = powerCurveChangePercent
        if let c = curve, c >= MetricBands.curveNoisePercent { return .stronger(c) }
        if let c = curve, c <= -MetricBands.curveNoisePercent { return .weaker(-c) }
        if let e = efficiencyChangePercent {
            switch MetricBands.efficiencyChange(e) {
            case .better: return .moreEfficient(e)
            case .worse: return .lessEfficient(-e)
            case .usual: break
            }
        }
        if curve != nil { return .sameAsLastYear }
        return .rides(rides)
    }

    /// Frische heute als Band (müde / im Training / frisch)
    public var formBand: MetricBands.FormBand? { today.map { MetricBands.form($0.form) } }
}

/// Eigener Schnitt der Leistung je Herzschlag
public struct EfficiencyBaseline: Codable, Equatable, Sendable {
    /// J je Herzschlag
    public var meanWorkPerHeartbeat: Double
    /// Zahl der vergleichbaren Fahrten
    public var rides: Int
    /// Abweichung der Fahrt vom Schnitt (%)
    public var deviationPercent: Double
}
