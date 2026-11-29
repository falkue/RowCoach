import Foundation

// Erweiterte Kennzahlen je Fahrt (docs/metriken/RECHERCHE.md). Reine Funktionen ohne UI: Eingabe ist ein
// gespeichertes Training, die Schwelle T (W) und die Pulszonen; gleiche Eingaben ergeben immer dasselbe Ergebnis.
//
// Grundregeln:
// - Pausen und Stopps zählen nicht: Ein Messpunkt ist „aktiv“, wenn Schlagzahl > 0 oder Leistung > 0. Jeder Messwert
//   gilt bis zum nächsten Zeitpunkt, höchstens 5 s (wie `HeartRateZones.secondsPerZone`, `ThresholdSeries`); Lücken
//   zählen nicht. Die aktiven Abschnitte werden auf ein 1-s-Raster über die reine Ruderzeit gelegt („Ticks“).
// - Glättung: nur für die gewichtete Leistung und den Variationskoeffizienten ein gleitender 30-s-Mittelwert der
//   Leistung (Coggan); alle anderen Kennzahlen arbeiten mit den ungeglätteten 1-s-Werten bzw. Mittelwerten.
// - Jede Kennzahl ist optional (`MetricValue.unavailable`) und nennt den Grund.

// MARK: - Bausteine

/// Grund, warum eine Kennzahl nicht berechnet werden kann
public enum MetricUnavailable: String, Codable, Sendable, Equatable, CaseIterable {
    /// zu wenig Ruderzeit für diese Kennzahl
    case tooShort
    /// kein oder zu wenig Puls (unter 80 % der Ruderzeit)
    case noHeartRate
    /// keine Schwelle gesetzt
    case noThreshold
    /// Belastung schwankt zu stark (Intervalle, Wechseltempo)
    case notSteady
    /// zu hart für eine aerobe Auswertung (über 90 % der Schwelle)
    case tooIntense
    /// Training mit Programm (Einteilung nur bei freien Fahrten)
    case structuredWorkout
    /// Strecke zu kurz (Einteilung ab 1000 m)
    case tooShortDistance
    /// keine Schlagzahl aufgezeichnet
    case noStrokeRate
    /// keine Pause von mindestens 60 s nach einer Belastung
    case noRecoveryPause
    /// keine Pulszonen bekannt
    case noZones
    /// zu wenige Bestwerte im nötigen Dauerbereich (Critical Power, 2000-m-Prognose)
    case notEnoughEfforts
    /// kein Intervallprogramm (weniger als 2 Belastungsphasen)
    case noIntervals
    /// Puls-Kennzahlen in den Einstellungen ausgeschaltet (pulssenkende Medikamente, Medizin-Review Nr. 9)
    case heartRateDisabled
    /// Puls unplausibel (Uhr misst evtl. die Schlagzahl; `WorkoutRecord.heartRateIsUnreliable`)
    case heartRateUnreliable
}

/// Wert einer Kennzahl oder der Grund, warum sie fehlt
public enum MetricValue<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    case value(Value)
    case unavailable(MetricUnavailable)

    public var value: Value? {
        if case .value(let v) = self { return v }
        return nil
    }

    public var reason: MetricUnavailable? {
        if case .unavailable(let r) = self { return r }
        return nil
    }
}

/// Schlagzahlklasse für Vergleiche von Meter und Arbeit pro Schlag (gleiche Klasse = vergleichbar)
public enum StrokeRateClass: Int, Codable, Sendable, CaseIterable, Comparable {
    /// unter 20 /min
    case below20 = 0
    /// 20–23 /min
    case from20to23 = 1
    /// 24–27 /min
    case from24to27 = 2
    /// 28–31 /min
    case from28to31 = 3
    /// ab 32 /min
    case from32 = 4

    public init(strokeRate spm: Double) {
        switch spm {
        case ..<20: self = .below20
        case ..<24: self = .from20to23
        case ..<28: self = .from24to27
        case ..<32: self = .from28to31
        default: self = .from32
        }
    }

    /// Grenzen als Text („20–23“), ohne Einheit
    public var range: String {
        switch self {
        case .below20: return "<20"
        case .from20to23: return "20–23"
        case .from24to27: return "24–27"
        case .from28to31: return "28–31"
        case .from32: return "≥32"
        }
    }

    public static func < (a: StrokeRateClass, b: StrokeRateClass) -> Bool { a.rawValue < b.rawValue }
}

/// Eine Sekunde reine Ruderzeit
struct MetricTick: Sendable {
    /// Sekunden seit Start (Uhrzeit des zugrunde liegenden Messpunkts)
    var time: Double
    var power: Double
    var heartRate: Double?
    var strokeRate: Double
    /// m/s
    var speed: Double
}

enum MetricTicks {
    /// Längste Gültigkeit eines Messwerts (s)
    static let maxHold: Double = 5

    static func isActive(_ s: WorkoutSample) -> Bool { s.strokeRate > 0 || s.power > 0 }

    /// Aktive Abschnitte auf ein 1-s-Raster über die reine Ruderzeit; Bruchteile werden über Abschnitte mitgenommen.
    static func make(_ samples: [WorkoutSample]) -> [MetricTick] {
        let sorted = samples.sorted { $0.time < $1.time }
        var out: [MetricTick] = []
        out.reserveCapacity(sorted.count)
        var acc = 0.0
        for (i, s) in sorted.enumerated() where isActive(s) {
            let hasNext = i + 1 < sorted.count
            let gap = hasNext ? sorted[i + 1].time - s.time : 1
            let dt = min(max(gap, 0), maxHold)
            guard dt > 0 else { continue }
            var speed = 0.0
            if hasNext, gap > 0, gap <= maxHold {
                speed = max(sorted[i + 1].distance - s.distance, 0) / gap
            } else if s.pace > 0, s.pace.isFinite {
                speed = 500 / s.pace
            }
            let hr = s.heartRate.flatMap { $0 > 0 ? Double($0) : nil }
            let tick = MetricTick(time: s.time, power: Double(max(s.power, 0)), heartRate: hr,
                                  strokeRate: Double(max(s.strokeRate, 0)), speed: speed)
            acc += dt
            while acc >= 1 - 1e-9 {
                out.append(tick)
                acc -= 1
            }
        }
        return out
    }

    /// Gleitender Mittelwert der Leistung über `window` Ticks (erst ab dem vollen Fenster)
    static func rolling(_ ticks: [MetricTick], window: Int) -> [Double] {
        guard window > 0, ticks.count >= window else { return [] }
        var out: [Double] = []
        out.reserveCapacity(ticks.count - window + 1)
        var sum = 0.0
        for (i, t) in ticks.enumerated() {
            sum += t.power
            if i >= window { sum -= ticks[i - window].power }
            if i >= window - 1 { out.append(sum / Double(window)) }
        }
        return out
    }

    /// Zusammenhängende Zeitspannen (Uhrzeit) einer Folge von Ticks; Lücken über 5 s trennen
    static func spans(_ ticks: ArraySlice<MetricTick>) -> [TimeSpan] {
        var out: [TimeSpan] = []
        for t in ticks {
            if let last = out.last, t.time - last.end <= maxHold {
                out[out.count - 1].end = max(last.end, t.time + 1)
            } else {
                out.append(TimeSpan(start: t.time, end: t.time + 1))
            }
        }
        return out
    }

    static func meanPower(_ ticks: ArraySlice<MetricTick>) -> Double {
        ticks.isEmpty ? 0 : ticks.reduce(0) { $0 + $1.power } / Double(ticks.count)
    }

    /// Mittlerer Puls und Anteil der Ticks mit Puls
    static func heartRate(_ ticks: ArraySlice<MetricTick>) -> (mean: Double, coverage: Double) {
        var sum = 0.0, n = 0
        for t in ticks { if let hr = t.heartRate { sum += hr; n += 1 } }
        guard n > 0, !ticks.isEmpty else { return (0, 0) }
        return (sum / Double(n), Double(n) / Double(ticks.count))
    }
}

// MARK: - Ergebnis

/// Zeitspanne einer Fahrt (s seit Start, Uhrzeit)
public struct TimeSpan: Codable, Equatable, Sendable {
    public var start: Double
    public var end: Double
    public init(start: Double, end: Double) {
        self.start = start
        self.end = end
    }
}

/// Puls-Drift (aerobe Entkopplung: Leistung zu Puls, erste gegen zweite Hälfte der ausgewerteten Rudersekunden)
public struct DecouplingResult: Codable, Equatable, Sendable {
    /// (EF1 − EF2) / EF1 × 100; positiv = Puls steigt bei gleicher Leistung (Drift), negativ = besser als 0
    public var percent: Double
    /// Watt pro Puls der ersten und zweiten Hälfte
    public var firstHalfEfficiency: Double
    public var secondHalfEfficiency: Double
    /// Uhrzeit (s seit Start) von Beginn, Mitte und Ende des ausgewerteten Abschnitts (für Diagramme)
    public var startTime: Double
    public var midTime: Double
    public var endTime: Double
    /// ausgewertete Ruderzeit (s)
    public var seconds: Double
    /// gewichtete Leistung des Abschnitts (W), für die Prüfung „unter 90 % der Schwelle“ im Verlauf
    public var weightedPower: Double
    /// ausgewertete Abschnitte der ersten und zweiten Hälfte (ohne Einrudern und Pausen; zum Markieren im Diagramm)
    public var firstHalfSpans: [TimeSpan]
    public var secondHalfSpans: [TimeSpan]
}

/// Gleichmässigkeit der Leistung
public struct VariabilityResult: Codable, Equatable, Sendable {
    /// Variationskoeffizient der 30-s-Mittel (%)
    public var coefficientOfVariation: Double
    /// gewichtete / mittlere Leistung
    public var variabilityIndex: Double
}

/// Einteilung: zweite gegen erste Hälfte der Distanz
public struct PacingResult: Codable, Equatable, Sendable {
    /// s/500 m der ersten und zweiten Hälfte (Ruderzeit)
    public var firstHalfPace: Double
    public var secondHalfPace: Double
    /// zweite − erste Hälfte (s/500 m); negativ = negativer Split (zweite Hälfte schneller)
    public var deltaSeconds: Double
    /// Delta in % des Tempos der ersten Hälfte
    public var deltaPercent: Double
}

/// Meter und Arbeit pro Schlag in einem Abschnitt
public struct StrokeStat: Codable, Equatable, Sendable {
    /// m pro Schlag
    public var distancePerStroke: Double
    /// J pro Schlag
    public var workPerStroke: Double
    /// mittlere Schlagzahl /min
    public var strokeRate: Double
    /// Ruderzeit des Abschnitts (s)
    public var seconds: Double
    /// Schläge im Abschnitt
    public var strokes: Double
}

public struct RateClassStrokeStat: Codable, Equatable, Sendable, Identifiable {
    public var rateClass: StrokeRateClass
    public var stat: StrokeStat
    public var id: Int { rateClass.rawValue }
}

public struct PhaseStrokeStat: Codable, Equatable, Sendable, Identifiable {
    /// Index der Phase im Programm
    public var index: Int
    public var kind: String
    public var label: String
    public var stat: StrokeStat
    public var id: Int { index }
}

/// Punkt der Kurve über die Zeit (1-min-Fenster der Ruderzeit)
public struct MinuteStrokePoint: Codable, Equatable, Sendable, Identifiable {
    /// Minute der Ruderzeit (0, 1, 2 …)
    public var minute: Int
    /// Uhrzeit (s seit Start) am Beginn des Fensters
    public var time: Double
    public var stat: StrokeStat
    public var power: Double
    public var heartRate: Double?
    public var id: Int { minute }
}

public struct StrokeMetrics: Codable, Equatable, Sendable {
    /// über die ganze Ruderzeit
    public var overall: StrokeStat
    /// je Schlagzahlklasse (nur Klassen mit mindestens 60 s)
    public var byRateClass: [RateClassStrokeStat]
    /// je Programmphase (leer ohne Programm)
    public var byPhase: [PhaseStrokeStat]
    /// je Minute Ruderzeit
    public var perMinute: [MinuteStrokePoint]
}

/// Pulsabfall nach einer Belastung
public struct RecoveryEvent: Codable, Equatable, Sendable, Identifiable {
    /// Uhrzeit (s seit Start) am Ende der Belastung
    public var time: Double
    /// Puls am Ende der Belastung (Mittel der letzten 5 s)
    public var endHeartRate: Double
    /// Puls 55–60 s danach
    public var heartRateAfter60s: Double
    /// Abfall in bpm (positiv = gesunken)
    public var drop: Double
    /// true = in der Pause weitergerudert (aktive Pause: Abfall kleiner, nicht mit dem Grenzwert vergleichen)
    public var activeRest: Bool
    public var id: Double { time }
}

public struct HeartRateRecovery: Codable, Equatable, Sendable {
    public var events: [RecoveryEvent]
    /// Mittel über alle Pausen
    public var meanDrop: Double
    /// Mittel nur über Pausen im Stillstand (nil, wenn alle aktiv waren)
    public var meanPassiveDrop: Double?
}

/// Alle erweiterten Kennzahlen einer Fahrt
public struct AdvancedMetricsResult: Codable, Equatable, Sendable {
    /// reine Ruderzeit ohne Pausen (s)
    public var activeSeconds: Double
    /// mittlere Leistung über die Ruderzeit (W)
    public var averagePower: Double
    /// mittlerer Puls über die Ruderzeit (nil ohne Puls)
    public var averageHeartRate: Double?
    /// Anteil der Ruderzeit mit Puls 0…1
    public var heartRateCoverage: Double

    /// gewichtete Leistung (30-s-Mittel, 4. Potenz, 4. Wurzel; W)
    public var weightedPower: MetricValue<Double>
    /// gewichtete Leistung / Schwelle (Anteil, 1 = Schwelle)
    public var intensity: MetricValue<Double>
    /// Stunden × Intensität² × 100 (1 h an der Schwelle = 100)
    public var loadPoints: MetricValue<Double>
    /// gewichtete Leistung / mittlerer Puls (W/bpm; für den Verlauf besser `workPerHeartbeat`)
    public var efficiency: MetricValue<Double>
    /// Leistung je Herzschlag: gewichtete Leistung × 60 / mittlerer Puls (J pro Herzschlag)
    public var workPerHeartbeat: MetricValue<Double>
    public var decoupling: MetricValue<DecouplingResult>
    public var variability: MetricValue<VariabilityResult>
    public var pacing: MetricValue<PacingResult>
    public var strokes: MetricValue<StrokeMetrics>
    /// Sekunden je Leistungszone 1…5 (Index 0…4, Zonen in % der Schwelle wie `TrainingZones`)
    public var powerZoneSeconds: MetricValue<[Double]>
    /// Sekunden je Pulszone 0…5 (wie `WorkoutSummary.heartRateZoneSeconds`)
    public var heartRateZoneSeconds: MetricValue<[Double]>
    public var recovery: MetricValue<HeartRateRecovery>
    /// beste mittlere Leistung je Dauer (Leistungskurve der Fahrt)
    public var powerCurve: [PowerCurvePoint]
    /// je Wiederholung eines Intervallprogramms
    public var intervals: MetricValue<IntervalAnalysis>
    /// Zeit locker / mittel / hart (nach Leistung, in Belastungsphasen nach Phasenziel)
    public var intensityAreas: MetricValue<IntensityAreas>

    /// Gleichmässige, aerobe Fahrt (für den Verlauf von Leistung pro Puls vergleichbar): ≥ 20 min, Puls, gleichmässig,
    /// Intensität unter 85 % der Schwelle
    public var isAerobicComparable: Bool
}

// MARK: - Berechnung

public enum AdvancedMetrics {
    /// Fenster der Glättung für die gewichtete Leistung (s, Coggan)
    public static let rollingWindow = 30
    /// Mindestdauer für gewichtete Leistung, Intensität und Belastungspunkte (s)
    public static let minWeightedSeconds: Double = 300
    /// Mindestdauer für Leistung pro Puls und Gleichmässigkeit (s)
    public static let minEfficiencySeconds: Double = 600
    /// Mindestanteil der Ruderzeit mit Puls
    public static let minHeartRateCoverage = 0.8
    /// Einrudern, das bei der Entkopplung wegfällt (s Ruderzeit)
    public static let decouplingWarmup: Double = 300
    /// Mindestdauer des ausgewerteten Abschnitts der Entkopplung (s)
    public static let minDecouplingSeconds: Double = 1200
    /// höchster Variabilitätsindex für die Entkopplung (gleichmässige Belastung)
    public static let maxSteadyVariabilityIndex = 1.10
    /// höchste Intensität (Anteil der Schwelle) für die Entkopplung
    public static let maxDecouplingIntensity = 0.90
    /// höchste Intensität für eine vergleichbare aerobe Einheit
    public static let maxAerobicIntensity = 0.85
    /// Mindestdauer einer vergleichbaren aeroben Einheit (s)
    public static let minAerobicSeconds: Double = 1200
    /// Mindestdistanz für die Einteilung (m)
    public static let minPacingDistance: Double = 1000
    /// Mindestdauer einer Belastung vor einer Pause für den Erholungspuls (s)
    public static let minWorkBeforeRecovery: Double = 120
    /// Pausenlänge für den Erholungspuls (s)
    public static let recoveryWindow: Double = 60
    /// Anteil der Schwelle, ab dem die letzten 2 min vor einer Pause als hart gelten (Beginn der Zone 4 „Schwelle“: 88 %)
    public static let hardRecoveryShare = 0.88

    /// - Parameter plan: Programm zu `header.workoutPlanId` (für Phasenziele bei Intensitätsbereichen und Erholungspuls)
    public static func compute(record: WorkoutRecord, threshold: Double?, zones: HeartRateZones?,
                               plan: WorkoutPlan? = nil) -> AdvancedMetricsResult {
        let ticks = MetricTicks.make(record.samples)
        let t = threshold.flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
        let all = ticks[...]
        let n = Double(ticks.count)
        let avgPower = MetricTicks.meanPower(all)
        let hr = MetricTicks.heartRate(all)
        let rolling = MetricTicks.rolling(ticks, window: rollingWindow)

        let weighted: MetricValue<Double> = n >= minWeightedSeconds && !rolling.isEmpty
            ? .value(weightedPower(rolling)) : .unavailable(.tooShort)
        let intensity: MetricValue<Double>
        let load: MetricValue<Double>
        if let w = weighted.value {
            if let t {
                let i = w / t
                intensity = .value(i)
                load = .value(n / 3600 * i * i * 100)
            } else {
                intensity = .unavailable(.noThreshold)
                load = .unavailable(.noThreshold)
            }
        } else {
            intensity = .unavailable(.tooShort)
            load = .unavailable(.tooShort)
        }

        let efficiency: MetricValue<Double>
        if n < minEfficiencySeconds {
            efficiency = .unavailable(.tooShort)
        } else if hr.coverage < minHeartRateCoverage || hr.mean <= 0 {
            efficiency = .unavailable(.noHeartRate)
        } else {
            efficiency = .value((weighted.value ?? avgPower) / hr.mean)
        }

        let variability: MetricValue<VariabilityResult>
        if n < minEfficiencySeconds || rolling.isEmpty || avgPower <= 0 {
            variability = .unavailable(.tooShort)
        } else {
            let mean = rolling.reduce(0, +) / Double(rolling.count)
            let sd = sqrt(rolling.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(rolling.count))
            variability = .value(VariabilityResult(coefficientOfVariation: mean > 0 ? sd / mean * 100 : 0,
                                                   variabilityIndex: (weighted.value ?? avgPower) / avgPower))
        }

        let comparable: Bool = {
            guard n >= minAerobicSeconds, efficiency.value != nil,
                  let vi = variability.value?.variabilityIndex, vi <= maxSteadyVariabilityIndex,
                  let i = intensity.value else { return false }
            return i < maxAerobicIntensity
        }()

        return AdvancedMetricsResult(
            activeSeconds: n, averagePower: avgPower, averageHeartRate: hr.coverage > 0 ? hr.mean : nil,
            heartRateCoverage: hr.coverage, weightedPower: weighted, intensity: intensity, loadPoints: load,
            efficiency: efficiency, workPerHeartbeat: efficiency.value.map { .value($0 * 60) } ?? efficiency,
            decoupling: decoupling(ticks, threshold: t), variability: variability,
            pacing: pacing(record: record, ticks: ticks), strokes: strokes(record: record, ticks: ticks),
            powerZoneSeconds: powerZones(ticks, threshold: t),
            heartRateZoneSeconds: heartRateZones(record: record, zones: zones),
            recovery: recovery(record: record, threshold: t, plan: plan),
            powerCurve: PowerCurve.points(samples: record.samples),
            intervals: IntervalAnalysis.make(record: record),
            intensityAreas: IntensityAreas.make(ticks: ticks, record: record, plan: plan, threshold: t),
            isAerobicComparable: comparable)
    }

    // MARK: Einzelne Kennzahlen

    /// (Mittel der 4. Potenzen)^(1/4) der geglätteten Leistung
    static func weightedPower(_ rolling: [Double]) -> Double {
        guard !rolling.isEmpty else { return 0 }
        let m4 = rolling.reduce(0) { $0 + pow($1, 4) } / Double(rolling.count)
        return pow(m4, 0.25)
    }

    /// Entkopplung nach Friel: nach 5 min Einrudern mindestens 20 min gleichmässig, mit Puls, unter 90 % der Schwelle.
    /// Je Hälfte (gleich viele Sekunden Ruderzeit) mittlere Leistung / mittlerer Puls.
    static func decoupling(_ ticks: [MetricTick], threshold: Double?) -> MetricValue<DecouplingResult> {
        let skip = Int(decouplingWarmup)
        guard ticks.count - skip >= Int(minDecouplingSeconds) else { return .unavailable(.tooShort) }
        let seg = Array(ticks[skip...])
        let hr = MetricTicks.heartRate(seg[...])
        guard hr.coverage >= minHeartRateCoverage else { return .unavailable(.noHeartRate) }
        let rolling = MetricTicks.rolling(seg, window: rollingWindow)
        let avg = MetricTicks.meanPower(seg[...])
        guard avg > 0, !rolling.isEmpty else { return .unavailable(.notSteady) }
        let w = weightedPower(rolling)
        guard w / avg <= maxSteadyVariabilityIndex else { return .unavailable(.notSteady) }
        if let t = threshold, w / t >= maxDecouplingIntensity { return .unavailable(.tooIntense) }
        let half = seg.count / 2
        let a = seg[..<half], b = seg[half...]
        let hrA = MetricTicks.heartRate(a), hrB = MetricTicks.heartRate(b)
        guard hrA.coverage >= minHeartRateCoverage, hrB.coverage >= minHeartRateCoverage, hrA.mean > 0, hrB.mean > 0
        else { return .unavailable(.noHeartRate) }
        let efA = MetricTicks.meanPower(a) / hrA.mean
        let efB = MetricTicks.meanPower(b) / hrB.mean
        guard efA > 0 else { return .unavailable(.notSteady) }
        return .value(DecouplingResult(percent: (efA - efB) / efA * 100, firstHalfEfficiency: efA,
                                       secondHalfEfficiency: efB, startTime: seg[0].time, midTime: seg[half].time,
                                       endTime: (seg.last?.time ?? 0) + 1, seconds: Double(seg.count),
                                       weightedPower: w, firstHalfSpans: MetricTicks.spans(a),
                                       secondHalfSpans: MetricTicks.spans(b)))
    }

    /// Einteilung über die Distanz: Ruderzeit bis zur halben Distanz gegen die Ruderzeit danach (nur frei gerudert)
    static func pacing(record: WorkoutRecord, ticks: [MetricTick]) -> MetricValue<PacingResult> {
        if record.header.workoutPlanId != nil { return .unavailable(.structuredWorkout) }
        let total = ticks.reduce(0) { $0 + $1.speed }
        guard total >= minPacingDistance else { return .unavailable(.tooShortDistance) }
        let half = total / 2
        var d = 0.0, tHalf = 0.0
        for (i, t) in ticks.enumerated() {
            if d + t.speed >= half {
                tHalf = Double(i) + (t.speed > 0 ? (half - d) / t.speed : 0)
                break
            }
            d += t.speed
        }
        let tTotal = Double(ticks.count)
        guard tHalf > 0, tTotal - tHalf > 0 else { return .unavailable(.tooShortDistance) }
        let p1 = tHalf / half * 500, p2 = (tTotal - tHalf) / half * 500
        return .value(PacingResult(firstHalfPace: p1, secondHalfPace: p2, deltaSeconds: p2 - p1,
                                   deltaPercent: (p2 - p1) / p1 * 100))
    }

    static func strokeStat(_ ticks: ArraySlice<MetricTick>) -> StrokeStat? {
        var strokes = 0.0, dist = 0.0, work = 0.0, secs = 0.0, rateSum = 0.0
        for t in ticks where t.strokeRate > 0 {
            strokes += t.strokeRate / 60
            dist += t.speed
            work += t.power
            secs += 1
            rateSum += t.strokeRate
        }
        guard strokes > 0, secs > 0 else { return nil }
        return StrokeStat(distancePerStroke: dist / strokes, workPerStroke: work / strokes, strokeRate: rateSum / secs,
                          seconds: secs, strokes: strokes)
    }

    /// Meter und Arbeit pro Schlag: über die Fahrt, je Schlagzahlklasse (≥ 60 s), je Programmphase und je Minute
    static func strokes(record: WorkoutRecord, ticks: [MetricTick]) -> MetricValue<StrokeMetrics> {
        guard ticks.count >= 120 else { return .unavailable(.tooShort) }
        guard let overall = strokeStat(ticks[...]), overall.seconds >= 60 else { return .unavailable(.noStrokeRate) }
        var byClass: [StrokeRateClass: [MetricTick]] = [:]
        for t in ticks where t.strokeRate > 0 { byClass[StrokeRateClass(strokeRate: t.strokeRate), default: []].append(t) }
        let classes = StrokeRateClass.allCases.compactMap { c -> RateClassStrokeStat? in
            guard let list = byClass[c], list.count >= 60, let s = strokeStat(list[...]) else { return nil }
            return RateClassStrokeStat(rateClass: c, stat: s)
        }
        let phases = (record.planPhases ?? []).compactMap { p -> PhaseStrokeStat? in
            let slice = ticks.filter { $0.time >= p.startTime && $0.time < p.endTime }
            guard let s = strokeStat(slice[...]) else { return nil }
            return PhaseStrokeStat(index: p.index, kind: p.kind, label: p.label, stat: s)
        }
        var minutes: [MinuteStrokePoint] = []
        var m = 0
        while m * 60 < ticks.count {
            let slice = ticks[(m * 60)..<min((m + 1) * 60, ticks.count)]
            if slice.count >= 30, let s = strokeStat(slice) {
                let hr = MetricTicks.heartRate(slice)
                minutes.append(MinuteStrokePoint(minute: m, time: slice.first?.time ?? 0, stat: s,
                                                 power: MetricTicks.meanPower(slice),
                                                 heartRate: hr.coverage >= 0.5 ? hr.mean : nil))
            }
            m += 1
        }
        return .value(StrokeMetrics(overall: overall, byRateClass: classes, byPhase: phases, perMinute: minutes))
    }

    /// Sekunden je Leistungszone (ungeglättete 1-s-Leistung, nur Ruderzeit)
    static func powerZones(_ ticks: [MetricTick], threshold: Double?) -> MetricValue<[Double]> {
        guard let t = threshold else { return .unavailable(.noThreshold) }
        guard !ticks.isEmpty else { return .unavailable(.tooShort) }
        var out = [Double](repeating: 0, count: 5)
        for tick in ticks { out[TrainingZones.zone(power: tick.power, threshold: t) - 1] += 1 }
        return .value(out)
    }

    /// Pulszonen: gespeicherte Werte der Zusammenfassung, sonst aus der Zeitreihe mit den übergebenen Zonen
    static func heartRateZones(record: WorkoutRecord, zones: HeartRateZones?) -> MetricValue<[Double]> {
        if let z = record.summary.heartRateZoneSeconds, z.reduce(0, +) > 0 { return .value(z) }
        guard record.samples.contains(where: { ($0.heartRate ?? 0) > 0 }) else { return .unavailable(.noHeartRate) }
        guard let zones else { return .unavailable(.noZones) }
        return .value(zones.secondsPerZone(record.samples))
    }

    /// Pulsabfall genau 60 s nach dem Ende jeder harten Belastung, sonst nichts.
    /// - Mit Programm (Pausenphasen vorhanden): Ende jeder Belastungsphase, auf die eine Pause von mindestens 60 s folgt.
    ///   Hart ist die Phase, wenn ihr Ziel hart ist (`WorkoutPhase.intensity()`, ab 60 s) oder ihre letzten 2 min im
    ///   Mittel über 88 % der Schwelle lagen.
    /// - Ohne Programm: jeder Stopp von mindestens 60 s nach mindestens 2 min Rudern, deren letzte 2 min im Mittel über
    ///   88 % der Schwelle lagen.
    /// Ohne Schwelle und ohne harte Phasenziele gibt es keinen Erholungspuls (`noThreshold`).
    static func recovery(record: WorkoutRecord, threshold: Double?, plan: WorkoutPlan?) -> MetricValue<HeartRateRecovery> {
        let samples = record.samples.sorted { $0.time < $1.time }
        guard samples.contains(where: { ($0.heartRate ?? 0) > 0 }) else { return .unavailable(.noHeartRate) }
        let series = ThresholdSeries(samples: samples)
        func hardByPower(_ e: Double) -> Bool {
            guard let t = threshold, let p = series.meanPower(from: e - minWorkBeforeRecovery, to: e) else { return false }
            return p >= hardRecoveryShare * t
        }
        var ends: [Double] = []
        var anyHardTarget = false
        let phases = record.planPhases ?? []
        if phases.contains(where: { $0.phaseKind == .rest }) {
            for (i, p) in phases.enumerated() where p.phaseKind == .work && i + 1 < phases.count {
                let next = phases[i + 1]
                guard next.phaseKind == .rest, next.duration >= recoveryWindow else { continue }
                let target = plan.flatMap { $0.phases.indices.contains(p.index) ? $0.phases[p.index].intensity() : nil }
                let hardTarget = target == .hard && p.duration >= 60
                if target == .hard { anyHardTarget = true }
                if hardTarget || (p.duration >= minWorkBeforeRecovery && hardByPower(p.endTime)) { ends.append(p.endTime) }
            }
        } else {
            var blockStart: Double?
            for (i, s) in samples.enumerated() {
                if MetricTicks.isActive(s) {
                    if blockStart == nil { blockStart = s.time }
                    continue
                }
                guard let start = blockStart else { continue }
                blockStart = nil
                let resume = samples[(i + 1)...].first(where: MetricTicks.isActive)?.time ?? (samples.last?.time ?? s.time)
                if s.time - start >= minWorkBeforeRecovery, resume - s.time >= recoveryWindow, hardByPower(s.time) {
                    ends.append(s.time)
                }
            }
        }
        if threshold == nil && !anyHardTarget { return .unavailable(.noThreshold) }
        var events: [RecoveryEvent] = []
        for e in ends {
            let endHR = series.heartRate(from: e - 5, to: e)
            let after = series.heartRate(from: e + recoveryWindow - 5, to: e + recoveryWindow)
            guard endHR.covered >= 3, after.covered >= 3 else { continue }
            let restPower = series.power(from: e + 5, to: e + recoveryWindow)
            let active = restPower.covered > 0 && restPower.mean > 20
            events.append(RecoveryEvent(time: e, endHeartRate: endHR.mean, heartRateAfter60s: after.mean,
                                        drop: endHR.mean - after.mean, activeRest: active))
        }
        guard !events.isEmpty else { return .unavailable(.noRecoveryPause) }
        let passive = events.filter { !$0.activeRest }
        return .value(HeartRateRecovery(events: events, meanDrop: events.reduce(0) { $0 + $1.drop } / Double(events.count),
                                        meanPassiveDrop: passive.isEmpty ? nil
                                            : passive.reduce(0) { $0 + $1.drop } / Double(passive.count)))
    }
}
