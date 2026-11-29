import Foundation

// Erweiterte Kennzahlen über mehrere Fahrten und Zeiträume (docs/metriken/RECHERCHE.md).
//
// Leistung: Die Zeitreihe jeder Fahrt wird genau einmal gelesen und zu einem `RideMetricsDigest` verdichtet (Codable,
// klein, ohne Zeitreihe). Die App hält die Digests zwischengespeichert (im Speicher bzw. als JSON) und baut sie nur
// für neue Fahrten oder nach einer neuen `formatVersion` neu. `MetricsTrend.compute` rechnet nur noch mit Digests.
// Alles, was von der Schwelle abhängt (Intensität, Belastungspunkte, Leistungszonen, Bereiche nach Leistung), steht
// nicht im Digest, sondern wird beim Auswerten mit der Schwelle zum Datum der Fahrt gerechnet; so bleibt der
// Zwischenspeicher gültig, wenn sich die Schwelle ändert.
//
// Begriffe der Ansicht: Trainingsstand (Code: fitness), Ermüdung (fatigue), Frische (form), Puls-Drift (decoupling),
// Leistung je Herzschlag (workPerHeartbeat).

/// Verdichtete Fahrt für die Auswertung über Zeiträume
public struct RideMetricsDigest: Codable, Equatable, Sendable, Identifiable {
    /// Bei Änderungen der Berechnung erhöhen; ältere Digests baut die App dann neu
    public static let currentFormatVersion = 3
    /// Breite der Klassen des Leistungshistogramms (W)
    public static let powerBinWidth: Double = 10
    /// Zahl der Klassen (0 … 1500 W; höhere Werte in der letzten Klasse)
    public static let powerBinCount = 150

    public var formatVersion: Int
    public var id: UUID
    public var date: Date
    /// false = Simulatorfahrt (zählt nie, wie `TrainingSession.countsInStats`)
    public var countsInStats: Bool
    /// Programm (`header.workoutPlanId`), für den Vergleich gleicher Intervalle
    public var workoutPlanId: String?
    /// reine Ruderzeit (s)
    public var activeSeconds: Double
    /// m
    public var distance: Double
    public var averagePower: Double
    public var weightedPower: Double?
    public var averageHeartRate: Double?
    public var heartRateCoverage: Double
    /// gewichtete Leistung / mittlerer Puls (W/bpm)
    public var efficiency: Double?
    public var variabilityIndex: Double?
    /// Puls-Drift ohne Prüfung der Intensität (die prüft `MetricsTrend` mit der Schwelle zum Datum)
    public var decouplingPercent: Double?
    /// gewichtete Leistung des Drift-Abschnitts (W)
    public var decouplingWeightedPower: Double?
    /// Sekunden je 10-W-Klasse der Ruderzeit (Index i = [10 i, 10 i + 10) W)
    public var powerHistogram: [Double]
    /// wie `powerHistogram`, aber nur Ticks ausserhalb von Belastungsphasen mit Ziel (für die Intensitätsbereiche)
    public var freePowerHistogram: [Double]
    /// Sekunden locker/mittel/hart nach Phasenziel
    public var targetAreas: IntensityAreas
    /// Sekunden je Pulszone 0…5
    public var heartRateZoneSeconds: [Double]?
    /// Meter und Arbeit pro Schlag je Schlagzahlklasse
    public var strokesByRateClass: [RateClassStrokeStat]
    /// Bestmarken der Fahrt (`EffortTarget.id` → Zeit in s bzw. Meter)
    public var efforts: [String: Double]
    /// Leistungskurve der Fahrt
    public var powerCurve: [PowerCurvePoint]
    /// Intervalle: mittlere Leistung und Abfall der Wiederholungen
    public var intervalMeanPower: Double?
    public var intervalFadePercent: Double?
    /// Erholungspuls: mittlerer Abfall 60 s nach harten Belastungen, getrennt nach Pausen im Stillstand und aktiven
    /// Pausen (ab Version 2; nur Phasen mit hartem Ziel, weil der Digest ohne Schwelle gerechnet wird)
    public var recoveryPassiveDrop: Double?
    public var recoveryActiveDrop: Double?
    /// true = Puls der Fahrt unplausibel (`WorkoutRecord.heartRateIsUnreliable`, ab Version 3): Puls-Werte sind dann
    /// entfernt, die Fahrt zählt nicht für Leistung je Herzschlag und Puls-Drift
    public var heartRateUnreliable: Bool?

    public init(id: UUID, date: Date, countsInStats: Bool = true, workoutPlanId: String? = nil, activeSeconds: Double,
                distance: Double = 0, averagePower: Double, weightedPower: Double?, averageHeartRate: Double? = nil,
                heartRateCoverage: Double = 0, efficiency: Double? = nil, variabilityIndex: Double? = nil,
                decouplingPercent: Double? = nil, decouplingWeightedPower: Double? = nil, powerHistogram: [Double] = [],
                freePowerHistogram: [Double]? = nil, targetAreas: IntensityAreas = .zero,
                heartRateZoneSeconds: [Double]? = nil, strokesByRateClass: [RateClassStrokeStat] = [],
                efforts: [String: Double] = [:], powerCurve: [PowerCurvePoint] = [], intervalMeanPower: Double? = nil,
                intervalFadePercent: Double? = nil, recoveryPassiveDrop: Double? = nil,
                recoveryActiveDrop: Double? = nil) {
        formatVersion = Self.currentFormatVersion
        self.id = id
        self.date = date
        self.countsInStats = countsInStats
        self.workoutPlanId = workoutPlanId
        self.activeSeconds = activeSeconds
        self.distance = distance
        self.averagePower = averagePower
        self.weightedPower = weightedPower
        self.averageHeartRate = averageHeartRate
        self.heartRateCoverage = heartRateCoverage
        self.efficiency = efficiency
        self.variabilityIndex = variabilityIndex
        self.decouplingPercent = decouplingPercent
        self.decouplingWeightedPower = decouplingWeightedPower
        self.powerHistogram = powerHistogram
        self.freePowerHistogram = freePowerHistogram ?? powerHistogram
        self.targetAreas = targetAreas
        self.heartRateZoneSeconds = heartRateZoneSeconds
        self.strokesByRateClass = strokesByRateClass
        self.efforts = efforts
        self.powerCurve = powerCurve
        self.intervalMeanPower = intervalMeanPower
        self.intervalFadePercent = intervalFadePercent
        self.recoveryPassiveDrop = recoveryPassiveDrop
        self.recoveryActiveDrop = recoveryActiveDrop
    }

    static func histogram(_ ticks: [MetricTick]) -> [Double] {
        var hist = [Double](repeating: 0, count: powerBinCount)
        for t in ticks { hist[min(max(Int(t.power / powerBinWidth), 0), powerBinCount - 1)] += 1 }
        return hist
    }

    /// Aus einem gespeicherten Training (liest die Zeitreihe einmal). `zones` nur für ältere Fahrten ohne
    /// gespeicherte Pulszonen; `plan` = Programm zu `header.workoutPlanId` (Phasenziele).
    public init(record: WorkoutRecord, zones: HeartRateZones?, plan: WorkoutPlan? = nil) {
        let m = AdvancedMetrics.compute(record: record, threshold: nil, zones: zones, plan: plan)
        let ticks = MetricTicks.make(record.samples)
        let split = IntensityAreas.splitByTarget(ticks: ticks, record: record, plan: plan)
        let simulated = record.header.device.source == .simulator && !record.isDemo
        let efforts = simulated ? [:] : BestEffortFinder.find(samples: record.samples)
        let recovery = m.recovery.value
        let active = recovery?.events.filter(\.activeRest) ?? []
        self.init(id: record.id, date: record.header.startDate, countsInStats: !simulated,
                  workoutPlanId: record.header.workoutPlanId, activeSeconds: m.activeSeconds,
                  distance: record.summary.distance, averagePower: m.averagePower,
                  weightedPower: m.weightedPower.value, averageHeartRate: m.averageHeartRate,
                  heartRateCoverage: m.heartRateCoverage, efficiency: m.efficiency.value,
                  variabilityIndex: m.variability.value?.variabilityIndex,
                  decouplingPercent: m.decoupling.value?.percent,
                  decouplingWeightedPower: m.decoupling.value?.weightedPower, powerHistogram: Self.histogram(ticks),
                  freePowerHistogram: Self.histogram(split.rest), targetAreas: split.byTarget,
                  heartRateZoneSeconds: m.heartRateZoneSeconds.value,
                  strokesByRateClass: m.strokes.value?.byRateClass ?? [],
                  efforts: Dictionary(uniqueKeysWithValues: efforts.map { ($0.key.id, $0.value) }),
                  powerCurve: m.powerCurve, intervalMeanPower: m.intervals.value?.meanPower,
                  intervalFadePercent: m.intervals.value?.fadePercent,
                  recoveryPassiveDrop: recovery?.meanPassiveDrop,
                  recoveryActiveDrop: active.isEmpty ? nil : active.reduce(0) { $0 + $1.drop } / Double(active.count))
        if record.heartRateIsUnreliable() {
            self = withoutHeartRate()
            heartRateUnreliable = true
        }
    }

    /// Leistung je Herzschlag (J)
    public var workPerHeartbeat: Double? { efficiency.map { $0 * 60 } }

    /// höchste mittlere Leistung über 20 min (W)
    public var best20MinPower: Double? { powerCurve.first { $0.duration == 1200 }?.power }

    /// Belastungspunkte zur Schwelle `t` (nil ohne gewichtete Leistung oder Schwelle)
    public func loadPoints(threshold t: Double?) -> Double? {
        guard let i = intensity(threshold: t) else { return nil }
        return activeSeconds / 3600 * i * i * 100
    }

    /// Intensität zur Schwelle `t` (Anteil)
    public func intensity(threshold t: Double?) -> Double? {
        guard let w = weightedPower, let t, t > 0 else { return nil }
        return w / t
    }

    private static func zoneSeconds(_ hist: [Double], threshold t: Double) -> [Double] {
        var out = [Double](repeating: 0, count: 5)
        for (i, s) in hist.enumerated() where s > 0 {
            let mid = (Double(i) + 0.5) * powerBinWidth
            out[TrainingZones.zone(power: mid, threshold: t) - 1] += s
        }
        return out
    }

    /// Sekunden je Leistungszone 1…5 (Index 0…4) aus dem Histogramm; jede Klasse zählt mit ihrer Mitte (± 5 W)
    public func powerZoneSeconds(threshold t: Double?) -> [Double]? {
        guard let t, t > 0, !powerHistogram.isEmpty else { return nil }
        return Self.zoneSeconds(powerHistogram, threshold: t)
    }

    /// Zeit locker/mittel/hart: Phasenziele plus die übrige Zeit nach Leistung; ohne Schwelle nur, wenn alles über
    /// Phasenziele abgedeckt ist
    public func intensityAreas(threshold t: Double?) -> IntensityAreas? {
        let restTotal = freePowerHistogram.reduce(0, +)
        if restTotal == 0 { return targetAreas.totalSeconds > 0 ? targetAreas : nil }
        guard let t, t > 0 else { return nil }
        let z = Self.zoneSeconds(freePowerHistogram, threshold: t)
        return targetAreas + IntensityAreas(easySeconds: z[0] + z[1], moderateSeconds: z[2] + z[3], hardSeconds: z[4])
    }

    /// Gleichmässige aerobe Einheit, vergleichbar für Leistung je Herzschlag: ≥ 20 min, mit Puls, Variabilitätsindex
    /// ≤ 1,10 und unter 85 % der Schwelle. Ohne Schwelle: höchstens 10 % der Pulszeit in Zone 4–5.
    public func isAerobicComparable(threshold t: Double?) -> Bool {
        guard activeSeconds >= AdvancedMetrics.minAerobicSeconds, efficiency != nil,
              let vi = variabilityIndex, vi <= AdvancedMetrics.maxSteadyVariabilityIndex else { return false }
        if let i = intensity(threshold: t) { return i < AdvancedMetrics.maxAerobicIntensity }
        guard let z = heartRateZoneSeconds, z.count >= 6 else { return false }
        let total = z.reduce(0, +)
        return total > 0 && (z[4] + z[5]) / total <= 0.10
    }

    /// Puls-Drift, wenn der Abschnitt unter 90 % der Schwelle lag (ohne Schwelle ohne diese Prüfung)
    public func decoupling(threshold t: Double?) -> Double? {
        guard let p = decouplingPercent else { return nil }
        if let w = decouplingWeightedPower, let t, t > 0, w / t >= AdvancedMetrics.maxDecouplingIntensity { return nil }
        return p
    }
}

/// Zeitraum der Auswertung (endet heute)
public enum MetricsRange: String, Codable, Sendable, CaseIterable {
    case week, month, threeMonths, year

    /// Tage einschliesslich heute
    public var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .threeMonths: return 91
        case .year: return 365
        }
    }
}

/// Wert einer Fahrt im Verlauf
public struct TrendPoint: Codable, Equatable, Sendable, Identifiable {
    public var date: Date
    public var rideId: UUID
    public var value: Double
    public var id: UUID { rideId }
}

/// Leistung je Herzschlag einer vergleichbaren aeroben Einheit
public struct EfficiencyPoint: Codable, Equatable, Sendable, Identifiable {
    public var date: Date
    public var rideId: UUID
    /// J pro Herzschlag
    public var workPerHeartbeat: Double
    /// Abweichung vom eigenen Schnitt vergleichbarer Fahrten der 90 Tage davor (%); nil unter 3 solchen Fahrten
    public var deviationPercent: Double?
    public var id: UUID { rideId }
}

/// Kennzahlen einer Kalenderwoche (Mo–So)
public struct WeekMetrics: Codable, Equatable, Sendable, Identifiable {
    public var start: Date
    public var rides: Int
    /// Ruderzeit (s)
    public var activeSeconds: Double
    /// Summe der Belastungspunkte der Ergometerfahrten (Fahrten ohne Schwelle zählen nicht)
    public var loadPoints: Double
    /// Belastungspunkte aus anderen Quellen (`ExternalLoad`)
    public var externalPoints: Double
    /// Sekunden je Pulszone 0…5
    public var heartRateZoneSeconds: [Double]
    /// Sekunden je Leistungszone 1…5 (Index 0…4)
    public var powerZoneSeconds: [Double]
    /// locker/mittel/hart (Fahrten ohne Bestimmung fehlen)
    public var intensityAreas: IntensityAreas
    /// Rampenrate: Trainingsstand am Ende der Woche (bzw. heute) minus am Ende der Vorwoche (Punkte pro Tag)
    public var fitnessChange: Double
    /// Belastungspunkte der Ergometerfahrten nach locker/mittel/hart: die Punkte jeder Fahrt nach dem Zeitanteil der
    /// Bereiche verteilt (für gestapelte Wochenbalken)
    public var areaPoints: AreaPoints = .zero
    public var id: Date { start }

    public var totalPoints: Double { loadPoints + externalPoints }
}

/// Trainingsstand, Ermüdung und Frische an einem Tag (Punkte pro Tag)
public struct FitnessPoint: Codable, Equatable, Sendable, Identifiable {
    public var date: Date
    /// Belastungspunkte des Tages (Ergometer und andere Quellen)
    public var load: Double
    /// Trainingsstand: exponentiell gewichtetes Mittel der Tagesbelastung über 42 Tage (Langzeitbelastung)
    public var fitness: Double
    /// Ermüdung: dasselbe über 7 Tage (Kurzzeitbelastung)
    public var fatigue: Double
    /// Frische: Trainingsstand − Ermüdung des Vortags
    public var form: Double
    public var id: Date { date }
}

public struct EffortBest: Codable, Equatable, Sendable {
    /// Zeit in s (Distanz) bzw. Meter (Zeit)
    public var value: Double
    public var rideId: UUID
    public var date: Date
}

/// Bestwerte im Zeitraum
public struct PeriodBests: Codable, Equatable, Sendable {
    /// `EffortTarget.id` → beste Marke im Zeitraum
    public var efforts: [String: EffortBest]
    /// beste mittlere Leistung je Dauer im Zeitraum
    public var powerCurve: [PowerCurvePoint]
    public var criticalPower: MetricValue<CriticalPowerResult>
    public var prognosis2k: MetricValue<Prognosis2k>
    public var best20MinPower: TrendPoint?
    /// beste Leistung je Herzschlag (J; nur vergleichbare aerobe Einheiten)
    public var bestWorkPerHeartbeat: TrendPoint?
    /// kleinste Puls-Drift (nur auswertbare Einheiten)
    public var lowestDecoupling: TrendPoint?
    /// meiste Belastungspunkte einer Fahrt
    public var maxRideLoad: TrendPoint?
    /// grösste Wochenbelastung
    public var maxWeekLoad: WeekMetrics?
}

/// Hinweis zur Rampenrate (docs/design/metriken-medizin-review.md, Befund 3): Der Trainingsstand steigt zwei Wochen
/// hintereinander um mehr als 5 Punkte pro Woche, bei einem Trainingsstand unter 45 schon um mehr als 3.
/// Vorgeschlagener Text (weich, ohne „Verletzungsrisiko“): „Deine Fitness steigt seit zwei Wochen schneller als
/// üblich. Das ist oft gewollt; plane bald eine leichtere Woche ein, damit dein Körper nachkommt.“
public struct RampHint: Codable, Equatable, Sendable {
    /// Anstieg des Trainingsstands in den letzten 7 Tagen bzw. in den 7 Tagen davor (Punkte pro Woche)
    public var lastWeek: Double
    public var weekBefore: Double
    /// geltende Grenze (5 bzw. 3 Punkte pro Woche)
    public var limit: Double
    /// heutiger Trainingsstand
    public var fitness: Double
}

/// Ergebnis der Auswertung über einen Zeitraum
public struct MetricsTrendResult: Codable, Equatable, Sendable {
    public var range: MetricsRange
    /// Beginn (Tagesanfang) und Ende (jetzt)
    public var start: Date
    public var end: Date
    /// gezählte Fahrten im Zeitraum
    public var rides: Int
    /// Leistung je Herzschlag je vergleichbarer aerober Einheit
    public var efficiency: [EfficiencyPoint]
    /// Steigung der Leistung je Herzschlag (J je Woche, lineare Regression); nil unter 3 Einheiten
    public var efficiencySlopePerWeek: Double?
    /// Puls-Drift je auswertbarer Einheit (%)
    public var decoupling: [TrendPoint]
    public var weeks: [WeekMetrics]
    /// ein Punkt je Tag im Zeitraum
    public var fitness: [FitnessPoint]
    /// false = weniger als 42 Tage Verlauf vor heute (Trainingsstand noch unsicher)
    public var fitnessReliable: Bool
    /// Rampenrate: Anstieg des Trainingsstands je Woche über die letzten 4 Wochen (nil unter 28 Tagen Verlauf)
    public var rampPerWeek: Double?
    /// Hinweis „Fitness steigt schnell“ (nil = kein Hinweis); fehlt in älteren Zwischenspeichern
    public var rampHint: RampHint?
    /// Meter pro Schlag je Schlagzahlklasse und Fahrt (Schlagzahl-Tempo-Profil, kein Technikmass)
    public var distancePerStroke: [StrokeRateClass: [TrendPoint]]
    /// Arbeit pro Schlag je Schlagzahlklasse und Fahrt
    public var workPerStroke: [StrokeRateClass: [TrendPoint]]
    /// locker/mittel/hart über den Zeitraum
    public var intensityAreas: IntensityAreas
    public var bests: PeriodBests
    /// true = mindestens eine Fahrt hatte keine Schwelle (Belastungspunkte und Leistungszonen fehlen dort)
    public var missingThreshold: Bool
    /// Leistungskurve desselben Zeitraums ein Jahr früher (leer ohne Fahrten damals)
    public var previousYearPowerCurve: [PowerCurvePoint] = []
    /// Anstieg des Trainingsstands in den letzten 7 Tagen und den 7 Tagen davor (Punkte; nil unter 7 bzw. 14 Tagen
    /// Verlauf)
    public var rampLastWeek: Double?
    public var rampPreviousWeek: Double?
    /// Steigung der Puls-Drift (Prozentpunkte je Woche); nil unter 3 Einheiten
    public var decouplingSlopePerWeek: Double?
    /// Änderung der Leistung je Herzschlag über den Zeitraum laut Regressionsgerade (%); nil unter
    /// `MetricsTrend.minEfficiencyTrendRides` Einheiten
    public var efficiencyChangePercent: Double?

    /// heutiger Stand (Bausteine für „Bereit für den Test“: Frische, Rampenrate, Trend der Leistung je Herzschlag)
    public var today: FitnessPoint? { fitness.last }
}

public enum MetricsTrend {
    /// Zeitkonstante des Trainingsstands (Tage, Coggan/TrainingPeaks)
    public static let fitnessDays: Double = 42
    /// Zeitkonstante der Ermüdung (Tage)
    public static let fatigueDays: Double = 7
    /// Zeitraum für den eigenen Schnitt der Leistung je Herzschlag (Tage)
    public static let baselineDays = 90
    /// Mindestzahl vergleichbarer Fahrten für den Schnitt
    public static let baselineMinRides = 3
    /// Mindestzahl vergleichbarer Fahrten, ab der der Trend der Leistung je Herzschlag gewertet wird (Medizin-Review
    /// Befund 5)
    public static let minEfficiencyTrendRides = 6
    /// Rampen-Hinweis: Anstieg pro Woche, zwei Wochen in Folge (Punkte pro Woche) …
    public static let rampHintLimit: Double = 5
    /// … bzw. bei einem Trainingsstand unter `rampLowFitness`
    public static let rampHintLimitLowFitness: Double = 3
    public static let rampLowFitness: Double = 45

    /// - Parameters:
    ///   - digests: alle verdichteten Fahrten (auch vor dem Zeitraum: sie tragen Trainingsstand, Ermüdung und den
    ///     eigenen Schnitt)
    ///   - threshold: Schwelle (W) zum Datum einer Fahrt; die App gibt heute die aktive Schwelle für alle Fahrten
    ///   - exponent: Exponent b des Schwellenprofils (für die 2000-m-Prognose)
    ///   - externalLoads: Tagesbelastung aus anderen Quellen (Wasser, andere Sportarten)
    public static func compute(digests: [RideMetricsDigest], range: MetricsRange, now: Date,
                               calendar: Calendar = TrainingCalendar.swiss(),
                               exponent: Double = ThresholdProfile.defaultExponent,
                               externalLoads: [ExternalLoad] = [],
                               threshold: (Date) -> Double?) -> MetricsTrendResult {
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -(range.days - 1), to: today) ?? today
        let counted = digests.filter { $0.countsInStats && $0.date <= now }.sorted { $0.date < $1.date }
        let inRange = counted.filter { $0.date >= start }
        let external = externalLoads.filter { $0.date <= now && $0.points > 0 }

        var efficiency: [EfficiencyPoint] = []
        var decoupling: [TrendPoint] = []
        var dps: [StrokeRateClass: [TrendPoint]] = [:]
        var wps: [StrokeRateClass: [TrendPoint]] = [:]
        var areas = IntensityAreas.zero
        var missingT = false
        for d in inRange {
            let t = threshold(d.date)
            if t == nil { missingT = true }
            if d.isAerobicComparable(threshold: t), let j = d.workPerHeartbeat {
                efficiency.append(EfficiencyPoint(date: d.date, rideId: d.id, workPerHeartbeat: j,
                                                  deviationPercent: efficiencyDeviation(of: d, history: counted,
                                                                                        threshold: threshold)))
            }
            if let p = d.decoupling(threshold: t) { decoupling.append(TrendPoint(date: d.date, rideId: d.id, value: p)) }
            for c in d.strokesByRateClass {
                dps[c.rateClass, default: []].append(TrendPoint(date: d.date, rideId: d.id, value: c.stat.distancePerStroke))
                wps[c.rateClass, default: []].append(TrendPoint(date: d.date, rideId: d.id, value: c.stat.workPerStroke))
            }
            if let a = d.intensityAreas(threshold: t) { areas = areas + a }
        }

        let fit = fitnessSeries(counted, external: external, from: start, to: today, calendar: calendar,
                                threshold: threshold)
        let weeks = weekMetrics(inRange, external: external, from: start, to: today, calendar: calendar,
                                fitnessByDay: fit.history, threshold: threshold)
        let slopeInput = efficiency.map { TrendPoint(date: $0.date, rideId: $0.rideId, value: $0.workPerHeartbeat) }
        let yearAgoStart = calendar.date(byAdding: .year, value: -1, to: start) ?? start
        let yearAgoEnd = calendar.date(byAdding: .year, value: -1, to: now) ?? now
        let previousYear = PowerCurve.best(counted.filter { $0.date >= yearAgoStart && $0.date <= yearAgoEnd }
            .map(\.powerCurve))

        var result = MetricsTrendResult(range: range, start: start, end: now, rides: inRange.count, efficiency: efficiency,
                                  efficiencySlopePerWeek: slopePerWeek(slopeInput), decoupling: decoupling,
                                  weeks: weeks, fitness: fit.points, fitnessReliable: fit.historyDays >= Int(fitnessDays),
                                  rampPerWeek: fit.ramp,
                                  rampHint: rampHint(fitnessByDay: fit.history, today: today, calendar: calendar),
                                  distancePerStroke: dps, workPerStroke: wps,
                                  intensityAreas: areas,
                                  bests: bests(inRange, weeks: weeks, efficiency: slopeInput, decoupling: decoupling,
                                               exponent: exponent, threshold: threshold),
                                  missingThreshold: missingT)
        result.previousYearPowerCurve = previousYear
        result.rampLastWeek = fit.weekRamps.last
        result.rampPreviousWeek = fit.weekRamps.previous
        result.decouplingSlopePerWeek = slopePerWeek(decoupling)
        result.efficiencyChangePercent = efficiencyChange(slopeInput)
        return result
    }

    /// Änderung (%) der Regressionsgeraden vom ersten zum letzten Punkt, gemessen am Wert der Geraden beim ersten
    /// Punkt; nil unter `minEfficiencyTrendRides` Punkten
    static func efficiencyChange(_ points: [TrendPoint]) -> Double? {
        guard points.count >= minEfficiencyTrendRides, let first = points.first?.date, let last = points.last?.date,
              let slope = slopePerWeek(points) else { return nil }
        let xs = points.map { $0.date.timeIntervalSince(first) / (7 * 86_400) }
        let n = Double(points.count)
        let mx = xs.reduce(0, +) / n, my = points.reduce(0) { $0 + $1.value } / n
        let startValue = my - slope * mx
        let span = last.timeIntervalSince(first) / (7 * 86_400)
        guard startValue > 0 else { return nil }
        return slope * span / startValue * 100
    }

    // MARK: Leistung je Herzschlag gegenüber dem eigenen Schnitt

    /// Abweichung (%) der Leistung je Herzschlag einer Fahrt vom Mittel der vergleichbaren aeroben Fahrten in den
    /// 90 Tagen davor (ohne die Fahrt selbst); nil unter 3 solchen Fahrten oder wenn die Fahrt nicht vergleichbar ist.
    public static func efficiencyDeviation(of ride: RideMetricsDigest, history: [RideMetricsDigest],
                                           threshold: (Date) -> Double?) -> Double? {
        efficiencyBaseline(of: ride, history: history, threshold: threshold)?.deviationPercent
    }

    /// Eigener Schnitt der Leistung je Herzschlag (J) aus den vergleichbaren aeroben Fahrten der 90 Tage vor der
    /// Fahrt, ihre Zahl und die Abweichung der Fahrt davon (%); nil wie bei `efficiencyDeviation`
    public static func efficiencyBaseline(of ride: RideMetricsDigest, history: [RideMetricsDigest],
                                          threshold: (Date) -> Double?) -> EfficiencyBaseline? {
        guard let j = ride.workPerHeartbeat, ride.isAerobicComparable(threshold: threshold(ride.date)) else { return nil }
        let from = ride.date.addingTimeInterval(-Double(baselineDays) * 86_400)
        let ref = history.filter { h in
            h.id != ride.id && h.countsInStats && h.date < ride.date && h.date >= from
                && h.isAerobicComparable(threshold: threshold(h.date))
        }.compactMap(\.workPerHeartbeat)
        guard ref.count >= baselineMinRides else { return nil }
        let mean = ref.reduce(0, +) / Double(ref.count)
        guard mean > 0 else { return nil }
        return EfficiencyBaseline(meanWorkPerHeartbeat: mean, rides: ref.count, deviationPercent: (j - mean) / mean * 100)
    }

    /// Eigener Schnitt des Erholungspulses (bpm) aus den Fahrten der 90 Tage vor `date`, getrennt nach Pausen im
    /// Stillstand (`passive`) und aktiven Pausen; nil unter 3 solchen Fahrten. Nur mit sich selbst vergleichen
    /// (Medizin-Review Befund 1).
    public static func recoveryBaseline(before date: Date, passive: Bool, excluding id: UUID? = nil,
                                        digests: [RideMetricsDigest]) -> (mean: Double, rides: Int)? {
        let from = date.addingTimeInterval(-Double(baselineDays) * 86_400)
        let ref = digests.filter { $0.countsInStats && $0.id != id && $0.date < date && $0.date >= from }
            .compactMap { passive ? $0.recoveryPassiveDrop : $0.recoveryActiveDrop }
        guard ref.count >= baselineMinRides else { return nil }
        return (ref.reduce(0, +) / Double(ref.count), ref.count)
    }

    // MARK: Wochen

    static func weekMetrics(_ rides: [RideMetricsDigest], external: [ExternalLoad], from start: Date, to today: Date,
                            calendar: Calendar, fitnessByDay: [Date: Double],
                            threshold: (Date) -> Double?) -> [WeekMetrics] {
        guard var week = calendar.dateInterval(of: .weekOfYear, for: start)?.start else { return [] }
        var out: [WeekMetrics] = []
        while week <= today {
            let next = calendar.date(byAdding: .day, value: 7, to: week) ?? week.addingTimeInterval(7 * 86_400)
            let lastDay = min(calendar.date(byAdding: .day, value: -1, to: next) ?? week, today)
            let prevDay = calendar.date(byAdding: .day, value: -1, to: week) ?? week
            var m = WeekMetrics(start: week, rides: 0, activeSeconds: 0, loadPoints: 0, externalPoints: 0,
                                heartRateZoneSeconds: [Double](repeating: 0, count: 6),
                                powerZoneSeconds: [Double](repeating: 0, count: 5), intensityAreas: .zero,
                                fitnessChange: (fitnessByDay[lastDay] ?? 0) - (fitnessByDay[prevDay] ?? 0))
            for r in rides where r.date >= week && r.date < next {
                let t = threshold(r.date)
                m.rides += 1
                m.activeSeconds += r.activeSeconds
                let points = r.loadPoints(threshold: t) ?? 0
                m.loadPoints += points
                if points > 0, let a = r.intensityAreas(threshold: t) {
                    m.areaPoints = m.areaPoints + AreaPoints.split(points, by: a)
                }
                if let z = r.heartRateZoneSeconds {
                    for i in 0..<min(z.count, 6) { m.heartRateZoneSeconds[i] += z[i] }
                }
                if let z = r.powerZoneSeconds(threshold: t) {
                    for i in 0..<5 { m.powerZoneSeconds[i] += z[i] }
                }
                if let a = r.intensityAreas(threshold: t) { m.intensityAreas = m.intensityAreas + a }
            }
            for e in external where e.date >= week && e.date < next { m.externalPoints += e.points }
            out.append(m)
            week = next
        }
        return out
    }

    // MARK: Trainingsstand, Ermüdung, Frische

    /// Tageswerte nach dem Impuls-Antwort-Prinzip (Banister) in der Form von Coggan: exponentiell gewichtete Mittel
    /// der täglichen Belastungspunkte, Stand_d = Stand_{d−1} + (Last_d − Stand_{d−1}) × (1 − e^(−1/42)),
    /// Ermüdung ebenso mit 7 Tagen, Frische_d = Stand_{d−1} − Ermüdung_{d−1}. Start bei 0 am Tag der ersten Fahrt
    /// bzw. ersten Belastung aus anderen Quellen.
    static func fitnessSeries(_ rides: [RideMetricsDigest], external: [ExternalLoad], from start: Date, to today: Date,
                              calendar: Calendar, threshold: (Date) -> Double?)
        -> (points: [FitnessPoint], history: [Date: Double], historyDays: Int, ramp: Double?,
            weekRamps: (last: Double?, previous: Double?)) {
        var daily: [Date: Double] = [:]
        for r in rides {
            daily[calendar.startOfDay(for: r.date), default: 0] += r.loadPoints(threshold: threshold(r.date)) ?? 0
        }
        for e in external { daily[calendar.startOfDay(for: e.date), default: 0] += e.points }
        let firstDay = (rides.map { calendar.startOfDay(for: $0.date) } + external.map { calendar.startOfDay(for: $0.date) })
            .min()
        let kFit = 1 - exp(-1 / fitnessDays), kFat = 1 - exp(-1 / fatigueDays)
        var fitness = 0.0, fatigue = 0.0
        var points: [FitnessPoint] = []
        var history: [Date: Double] = [:]
        var d = min(firstDay ?? start, start)
        while d <= today {
            let load = daily[d] ?? 0
            let form = fitness - fatigue
            fitness += (load - fitness) * kFit
            fatigue += (load - fatigue) * kFat
            history[d] = fitness
            if d >= start { points.append(FitnessPoint(date: d, load: load, fitness: fitness, fatigue: fatigue, form: form)) }
            d = calendar.date(byAdding: .day, value: 1, to: d) ?? today.addingTimeInterval(86_400)
        }
        guard let first = firstDay else { return (points, history, 0, nil, (nil, nil)) }
        let days = calendar.dateComponents([.day], from: first, to: today).day ?? 0
        var ramp: Double?
        if days >= 28, let back = calendar.date(byAdding: .day, value: -28, to: today), let then = history[back] {
            ramp = (fitness - then) / 4
        }
        func back(_ n: Int) -> Double? {
            calendar.date(byAdding: .day, value: -n, to: today).flatMap { history[$0] }
        }
        var lastWeek: Double?, previousWeek: Double?
        if days >= 7, let w1 = back(7) { lastWeek = fitness - w1 }
        if days >= 14, let w1 = back(7), let w2 = back(14) { previousWeek = w1 - w2 }
        return (points, history, days, ramp, (lastWeek, previousWeek))
    }

    /// Rampen-Hinweis aus dem Trainingsstand je Tag: heute gegen vor 7 Tagen und vor 7 gegen vor 14 Tagen; beide
    /// Anstiege über der Grenze (5, bzw. 3 bei Trainingsstand < 45). nil ohne 14 Tage Verlauf.
    public static func rampHint(fitnessByDay: [Date: Double], today: Date, calendar: Calendar) -> RampHint? {
        let day = calendar.startOfDay(for: today)
        guard let d7 = calendar.date(byAdding: .day, value: -7, to: day),
              let d14 = calendar.date(byAdding: .day, value: -14, to: day),
              let now = fitnessByDay[day], let f7 = fitnessByDay[d7], let f14 = fitnessByDay[d14] else { return nil }
        let limit = now < rampLowFitness ? rampHintLimitLowFitness : rampHintLimit
        let last = now - f7, before = f7 - f14
        guard last > limit, before > limit else { return nil }
        return RampHint(lastWeek: last, weekBefore: before, limit: limit, fitness: now)
    }

    // MARK: Bestwerte und Steigung

    static func bests(_ rides: [RideMetricsDigest], weeks: [WeekMetrics], efficiency: [TrendPoint],
                      decoupling: [TrendPoint], exponent: Double, threshold: (Date) -> Double?) -> PeriodBests {
        var efforts: [String: EffortBest] = [:]
        var best20: TrendPoint?
        var maxLoad: TrendPoint?
        for r in rides {
            for (key, v) in r.efforts {
                guard let target = EffortTarget(id: key) else { continue }
                if let cur = efforts[key], !target.isBetter(v, than: cur.value) { continue }
                efforts[key] = EffortBest(value: v, rideId: r.id, date: r.date)
            }
            if let p = r.best20MinPower, p > (best20?.value ?? -1) { best20 = TrendPoint(date: r.date, rideId: r.id, value: p) }
            if let l = r.loadPoints(threshold: threshold(r.date)), l > (maxLoad?.value ?? -1) {
                maxLoad = TrendPoint(date: r.date, rideId: r.id, value: l)
            }
        }
        let curve = PowerCurve.best(rides.map(\.powerCurve))
        let maxWeek = weeks.filter { $0.totalPoints > 0 }.max { $0.totalPoints < $1.totalPoints }
        return PeriodBests(efforts: efforts, powerCurve: curve, criticalPower: CriticalPower.fit(curve),
                           prognosis2k: Prognosis2kModel.predict(curve: curve, exponent: exponent),
                           best20MinPower: best20, bestWorkPerHeartbeat: efficiency.max { $0.value < $1.value },
                           lowestDecoupling: decoupling.min { $0.value < $1.value }, maxRideLoad: maxLoad,
                           maxWeekLoad: maxWeek)
    }

    /// Steigung der linearen Regression (Wert je Woche); nil unter 3 Punkten oder ohne zeitliche Streuung
    static func slopePerWeek(_ points: [TrendPoint]) -> Double? {
        guard points.count >= 3, let t0 = points.first?.date else { return nil }
        let xs = points.map { $0.date.timeIntervalSince(t0) / (7 * 86_400) }
        let ys = points.map(\.value)
        let n = Double(points.count)
        let mx = xs.reduce(0, +) / n, my = ys.reduce(0, +) / n
        let sxx = xs.reduce(0) { $0 + ($1 - mx) * ($1 - mx) }
        guard sxx > 1e-9 else { return nil }
        let sxy = zip(xs, ys).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) }
        return sxy / sxx
    }
}
