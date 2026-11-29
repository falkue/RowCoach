import Foundation

// Leistungskurve, Critical Power, 2000-m-Prognose, Intervalle, Intensitätsbereiche und Belastung aus anderen Quellen
// (docs/metriken/RECHERCHE.md). Reine Funktionen, nur Foundation.

// MARK: - Leistungskurve

/// Beste mittlere Leistung über eine Dauer
public struct PowerCurvePoint: Codable, Equatable, Sendable, Identifiable {
    /// s
    public var duration: Double
    /// W
    public var power: Double
    public var id: Double { duration }

    public init(duration: Double, power: Double) {
        self.duration = duration
        self.power = power
    }
}

public enum PowerCurve {
    /// 10 s, 30 s, 1, 2, 3, 4, 10, 20, 30, 60 min (3 min zusätzlich für Critical Power)
    public static let durations: [Double] = [10, 30, 60, 120, 180, 240, 600, 1200, 1800, 3600]

    /// Leistungskurve einer Fahrt über die Uhrzeit (Pausen zählen mit 0 W, wie bei den Bestmarken), nur Dauern, die
    /// in die Fahrt passen
    public static func points(samples: [WorkoutSample]) -> [PowerCurvePoint] {
        guard !samples.isEmpty else { return [] }
        let series = ThresholdSeries(samples: samples)
        return durations.compactMap { d in
            series.maxMeanPower(duration: d).map { PowerCurvePoint(duration: d, power: $0.power) }
        }
    }

    /// Höchster Wert je Dauer über mehrere Kurven
    public static func best(_ curves: [[PowerCurvePoint]]) -> [PowerCurvePoint] {
        var best: [Double: Double] = [:]
        for c in curves { for p in c where p.power > (best[p.duration] ?? -1) { best[p.duration] = p.power } }
        return durations.compactMap { d in best[d].map { PowerCurvePoint(duration: d, power: $0) } }
    }
}

// MARK: - Critical Power (2-Parameter-Modell)

public struct CriticalPowerResult: Codable, Equatable, Sendable {
    /// Critical Power (W): Leistung, die sich theoretisch sehr lange halten lässt
    public var criticalPower: Double
    /// Arbeitsvorrat über der Critical Power (J)
    public var wPrime: Double
    /// Standardfehler der beiden Parameter aus der Regression (W bzw. J)
    public var criticalPowerError: Double
    public var wPrimeError: Double
    /// Bestimmtheitsmass der Regression Arbeit über Zeit
    public var r2: Double
    /// verwendete Dauern (s)
    public var durations: [Double]
}

public enum CriticalPower {
    /// Bereich der Dauern für das Modell (s, 3–20 min)
    public static let validRange: ClosedRange<Double> = 180...1200
    /// Mindestzahl der Punkte im Bereich
    public static let minPoints = 3

    /// Lineares Arbeit-Zeit-Modell W = W′ + CP · t (Monod & Scherrer; Hill) über die Bestwerte von 3–20 min.
    /// Braucht mindestens 3 Punkte, die längste Dauer mindestens das Dreifache der kürzesten; Bestwerte sollten echte
    /// Maximalleistungen sein, sonst liegt CP zu tief.
    public static func fit(_ curve: [PowerCurvePoint]) -> MetricValue<CriticalPowerResult> {
        let pts = curve.filter { validRange.contains($0.duration) && $0.power > 0 }
        guard pts.count >= minPoints, let lo = pts.map(\.duration).min(), let hi = pts.map(\.duration).max(),
              hi >= 3 * lo else { return .unavailable(.notEnoughEfforts) }
        let xs = pts.map(\.duration), ys = pts.map { $0.power * $0.duration }
        let n = Double(pts.count)
        let mx = xs.reduce(0, +) / n, my = ys.reduce(0, +) / n
        let sxx = xs.reduce(0) { $0 + ($1 - mx) * ($1 - mx) }
        let sxy = zip(xs, ys).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) }
        let syy = ys.reduce(0) { $0 + ($1 - my) * ($1 - my) }
        guard sxx > 0 else { return .unavailable(.notEnoughEfforts) }
        let cp = sxy / sxx, wp = my - cp * mx
        guard cp > 0, wp > 0 else { return .unavailable(.notEnoughEfforts) }
        let sse = zip(xs, ys).reduce(0) { $0 + pow($1.1 - (wp + cp * $1.0), 2) }
        let s2 = n > 2 ? sse / (n - 2) : 0
        let seCP = sqrt(s2 / sxx)
        let seW = sqrt(s2 * (1 / n + mx * mx / sxx))
        return .value(CriticalPowerResult(criticalPower: cp, wPrime: wp, criticalPowerError: seCP, wPrimeError: seW,
                                          r2: syy > 0 ? 1 - sse / syy : 1, durations: xs))
    }
}

// MARK: - 2000-m-Prognose

public struct Prognosis2k: Codable, Equatable, Sendable {
    /// erwartete Zeit (s)
    public var time: Double
    /// Spanne (s) aus dem Exponenten b ± 0,05
    public var fastest: Double
    public var slowest: Double
    /// Grundlage: Dauer (s) und Leistung (W) des Bestwerts, der die höchste Schwelle ergibt
    public var basisDuration: Double
    public var basisPower: Double
    /// daraus geschätzte Schwelle (W)
    public var threshold: Double
}

public enum Prognosis2kModel {
    /// Bereich der Bestwerte für die Prognose (s, 3–60 min; wie `ThresholdMath.thresholdFromEffort`)
    public static let validRange: ClosedRange<Double> = 180...3600
    /// Unsicherheit des Exponenten für die Spanne (eigene Annahme)
    public static let exponentSpread = 0.05

    /// Prognose mit dem Potenzgesetz des Schwellenprofils (P(t2) = P(t1) · (t2/t1)^(−b), „Paul's Law“-Familie):
    /// je Bestwert zwischen 3 und 60 min die Schwelle T = P · (t/1800)^b, die höchste zählt, daraus die gleichwertige
    /// 2000-m-Zeit (`ThresholdMath.equivalentBest2k`). Spanne: dieselbe Rechnung mit b − 0,05 und b + 0,05.
    /// Gilt nur, wenn der Bestwert eine echte Maximalleistung war; sonst ist die Prognose zu langsam.
    public static func predict(curve: [PowerCurvePoint], exponent b: Double) -> MetricValue<Prognosis2k> {
        let pts = curve.filter { validRange.contains($0.duration) && $0.power > 0 }
        guard let best = pts.max(by: {
            ThresholdMath.thresholdFromEffort(power: $0.power, duration: $0.duration, b: b)
                < ThresholdMath.thresholdFromEffort(power: $1.power, duration: $1.duration, b: b)
        }) else { return .unavailable(.notEnoughEfforts) }
        func time(_ e: Double) -> Double {
            let t = ThresholdMath.thresholdFromEffort(power: best.power, duration: best.duration, b: e)
            return ThresholdMath.equivalentBest2k(threshold: t, b: e)
        }
        let t = ThresholdMath.thresholdFromEffort(power: best.power, duration: best.duration, b: b)
        let central = time(b)
        let variants = [time(max(b - exponentSpread, 0.01)), time(b + exponentSpread), central]
        return .value(Prognosis2k(time: central, fastest: variants.min() ?? central, slowest: variants.max() ?? central,
                                  basisDuration: best.duration, basisPower: best.power, threshold: t))
    }
}

// MARK: - Intervalle

/// Eine Wiederholung (Belastungsphase) eines Intervallprogramms
public struct IntervalRep: Codable, Equatable, Sendable, Identifiable {
    /// Index der Phase im Programm
    public var index: Int
    public var label: String
    /// s
    public var duration: Double
    /// m
    public var distance: Double
    /// mittlere Leistung (W)
    public var power: Double
    /// s/500 m
    public var pace: Double?
    public var strokeRate: Double?
    public var peakHeartRate: Int?
    public var averageHeartRate: Int?
    public var completed: Bool
    public var id: Int { index }
}

public struct IntervalAnalysis: Codable, Equatable, Sendable {
    public var reps: [IntervalRep]
    /// mittlere Leistung der fertig geruderten Wiederholungen (W)
    public var meanPower: Double
    /// Abfall der Leistung von der ersten zur letzten fertigen Wiederholung in % der ersten (positiv = gesunken)
    public var fadePercent: Double?
}

/// Vergleichswert einer früheren Fahrt desselben Programms
public struct IntervalHistoryEntry: Codable, Equatable, Sendable, Identifiable {
    public var rideId: UUID
    public var date: Date
    public var meanPower: Double
    public var fadePercent: Double?
    public var id: UUID { rideId }
}

extension IntervalAnalysis {
    /// Wiederholungen = Belastungsphasen ab 20 s; nil-Grund `noIntervals` bei weniger als 2. Plan gegen Ist je Phase
    /// (Ziel und Ampel) liefert `IntervalEvaluation.evaluate`.
    public static func make(record: WorkoutRecord) -> MetricValue<IntervalAnalysis> {
        let work = (record.planPhases ?? []).filter { $0.phaseKind == .work && $0.duration >= 20 && $0.skipped != true }
        guard work.count >= 2 else { return .unavailable(.noIntervals) }
        let series = ThresholdSeries(samples: record.samples)
        let reps = work.map { p -> IntervalRep in
            let inPhase = record.samples.filter { $0.time >= p.startTime && $0.time < p.endTime }
            let peak = inPhase.compactMap(\.heartRate).filter { $0 > 0 }.max()
            return IntervalRep(index: p.index, label: p.label, duration: p.duration, distance: p.distance,
                               power: series.power(from: p.startTime, to: p.endTime).mean, pace: p.averagePace,
                               strokeRate: p.averageStrokeRate, peakHeartRate: peak,
                               averageHeartRate: p.averageHeartRate, completed: p.completed)
        }
        let done = reps.filter(\.completed)
        let mean = done.isEmpty ? 0 : done.reduce(0) { $0 + $1.power } / Double(done.count)
        var fade: Double?
        if done.count >= 2, let first = done.first, let last = done.last, first.power > 0 {
            fade = (first.power - last.power) / first.power * 100
        }
        return .value(IntervalAnalysis(reps: reps, meanPower: mean, fadePercent: fade))
    }

    /// Die letzten `limit` Fahrten desselben Programms vor `date`, neueste zuerst
    public static func history(planId: String, before date: Date, digests: [RideMetricsDigest],
                               limit: Int = 5) -> [IntervalHistoryEntry] {
        digests.filter { $0.countsInStats && $0.workoutPlanId == planId && $0.date < date }
            .compactMap { d -> IntervalHistoryEntry? in
                guard let p = d.intervalMeanPower else { return nil }
                return IntervalHistoryEntry(rideId: d.id, date: d.date, meanPower: p, fadePercent: d.intervalFadePercent)
            }
            .sorted { $0.date > $1.date }
            .prefix(limit)
            .map { $0 }
    }

    /// Abweichung der mittleren Leistung gegenüber dem Mittel der Vergleichsfahrten (%); nil ohne Vergleich
    public func change(versus history: [IntervalHistoryEntry]) -> Double? {
        guard !history.isEmpty else { return nil }
        let ref = history.reduce(0) { $0 + $1.meanPower } / Double(history.count)
        return ref > 0 ? (meanPower - ref) / ref * 100 : nil
    }
}

// MARK: - Intensitätsbereiche

/// Zeit in drei Bereichen (Seiler): locker = Zone 1–2 (unter 75 % der Schwelle), mittel = Zone 3–4 (75–102 %),
/// hart = Zone 5 (ab 102 %). In Belastungsphasen eines Programms zählt das Phasenziel, weil der Puls nachläuft und
/// kurze harte Stücke sonst zu niedrig landen.
public struct IntensityAreas: Codable, Equatable, Sendable {
    public var easySeconds: Double
    public var moderateSeconds: Double
    public var hardSeconds: Double

    public init(easySeconds: Double, moderateSeconds: Double, hardSeconds: Double) {
        self.easySeconds = easySeconds
        self.moderateSeconds = moderateSeconds
        self.hardSeconds = hardSeconds
    }

    public var totalSeconds: Double { easySeconds + moderateSeconds + hardSeconds }
    /// Anteil locker 0…1 (Ziel bei 80/20: etwa 0,8)
    public var easyShare: Double? { totalSeconds > 0 ? easySeconds / totalSeconds : nil }

    public static func + (a: IntensityAreas, b: IntensityAreas) -> IntensityAreas {
        IntensityAreas(easySeconds: a.easySeconds + b.easySeconds, moderateSeconds: a.moderateSeconds + b.moderateSeconds,
                       hardSeconds: a.hardSeconds + b.hardSeconds)
    }

    public static let zero = IntensityAreas(easySeconds: 0, moderateSeconds: 0, hardSeconds: 0)

    /// Bereich 0 locker, 1 mittel, 2 hart einer Leistungszone 1…5
    static func area(zone: Int) -> Int { zone <= 2 ? 0 : (zone <= 4 ? 1 : 2) }

    /// Zeit nach Phasenziel (Belastungsphasen mit Ziel) und die übrigen Ticks
    static func splitByTarget(ticks: [MetricTick], record: WorkoutRecord, plan: WorkoutPlan?)
        -> (byTarget: IntensityAreas, rest: [MetricTick]) {
        var spans: [(start: Double, end: Double, area: Int)] = []
        if let plan {
            for p in record.planPhases ?? [] where p.phaseKind == .work && plan.phases.indices.contains(p.index) {
                switch plan.phases[p.index].intensity() {
                case .easy: spans.append((p.startTime, p.endTime, 0))
                case .moderate: spans.append((p.startTime, p.endTime, 1))
                case .hard: spans.append((p.startTime, p.endTime, 2))
                case .rest: break
                }
            }
        }
        var secs = [0.0, 0, 0]
        var rest: [MetricTick] = []
        for t in ticks {
            if let s = spans.first(where: { t.time >= $0.start && t.time < $0.end }) { secs[s.area] += 1 } else { rest.append(t) }
        }
        return (IntensityAreas(easySeconds: secs[0], moderateSeconds: secs[1], hardSeconds: secs[2]), rest)
    }

    static func byPower(_ ticks: [MetricTick], threshold t: Double) -> IntensityAreas {
        var secs = [0.0, 0, 0]
        for tick in ticks { secs[area(zone: TrainingZones.zone(power: tick.power, threshold: t))] += 1 }
        return IntensityAreas(easySeconds: secs[0], moderateSeconds: secs[1], hardSeconds: secs[2])
    }

    static func make(ticks: [MetricTick], record: WorkoutRecord, plan: WorkoutPlan?,
                     threshold: Double?) -> MetricValue<IntensityAreas> {
        guard !ticks.isEmpty else { return .unavailable(.tooShort) }
        let split = splitByTarget(ticks: ticks, record: record, plan: plan)
        if split.rest.isEmpty { return .value(split.byTarget) }
        guard let t = threshold else { return .unavailable(.noThreshold) }
        return .value(split.byTarget + byPower(split.rest, threshold: t))
    }
}

// MARK: - Belastung aus anderen Quellen

/// Tagesbelastung aus einer anderen Quelle (Rudern auf dem Wasser, andere Sportarten aus Apple Health). Zählt für
/// Trainingsstand, Ermüdung und Frische und in der Wochensumme, aber nicht in den Kennzahlen der Ergometerfahrten.
public struct ExternalLoad: Codable, Equatable, Sendable {
    public var date: Date
    /// Belastungspunkte (gleiche Skala: 1 h an der Schwelle = 100)
    public var points: Double
    /// Herkunft, z. B. „health.cycling“ (frei, nur zur Anzeige)
    public var source: String

    public init(date: Date, points: Double, source: String) {
        self.date = date
        self.points = points
        self.source = source
    }

    /// Punkte nach Puls (ähnlich TRIMP bzw. Puls-Belastungspunkten): Stunden × ((Puls − Ruhe) / (Schwellenpuls − Ruhe))²
    /// × 100, der Anteil auf 0…1,5 begrenzt. 1 h am Schwellenpuls = 100. Grobe Näherung für Einheiten ohne Leistung.
    public static func heartRatePoints(durationSeconds: Double, averageHeartRate: Double, restHR: Double,
                                       thresholdHR: Double) -> Double? {
        guard durationSeconds > 0, thresholdHR > restHR, averageHeartRate > 0 else { return nil }
        let i = min(max((averageHeartRate - restHR) / (thresholdHR - restHR), 0), 1.5)
        return durationSeconds / 3600 * i * i * 100
    }
}
