import Foundation

// MARK: - Pulsüberwachung in der Fahrt (docs/schwelle/SPEC.md 9 „Automatisch“)

/// Zwei dezente Sicherheitsmeldungen während der Fahrt, beide ohne Abbruch:
/// - **„Pulsgurt prüfen“**: Puls über Maximalpuls + 8 über mindestens 10 s (unplausibel) oder ein Sprung von mehr als
///   30 Schlägen pro Sekunde zwischen zwei Messwerten. Die Meldung bleibt 15 s nach dem letzten Befund stehen.
/// - **„Puls fehlt“**: nur während eines Stufentests (`watchMissing`): mehr als 15 s ohne gültigen Messwert. Die
///   Auswertung zählt solche Lücken nicht (die Stufe braucht 45 s Puls in der letzten Minute) und vermerkt
///   `EvaluationNote.heartRateMissing` (`ThresholdSeries.longestHeartRateGap`).
/// - **„Puls wirkt unplausibel“** (Medizin-Review Nr. 5, docs/design/metriken-medizin-review.md): Uhren am Handgelenk
///   messen beim Rudern oft die Schlagzahl statt des Pulses. Befund, wenn der Puls mindestens 60 s auf ±3 an der
///   Schlagzahl oder ihrem Doppelten klebt, oder wenn er bei hoher Leistung (≥ 90 % der Schwelle seit ≥ 2 min)
///   mindestens 60 s unter 55 % des Maximalpulses liegt (ohne Maximalpuls: unter 90). Der Befund bleibt für die
///   ganze Fahrt stehen (`implausible`); die App zeigt ihn einmal als Banner und markiert die Fahrt
///   (`WorkoutRecord.heartRateUnreliable`).
///
/// Die App ruft `update` einmal je Takt (1 s) und bei jedem neuen Messwert auf; `heartRate` ist nil, wenn kein frischer
/// Messwert vorliegt (Gurt getrennt, kein Hautkontakt, PM5 meldet nichts).
public struct HeartRateSafetyMonitor: Equatable, Sendable {
    /// Schläge über dem Maximalpuls, ab denen ein Wert unplausibel ist
    public static let implausibleMargin = 8
    /// so lange muss der Puls unplausibel hoch sein (s)
    public static let implausibleSeconds: Double = 10
    /// Sprung pro Sekunde, ab dem ein Wert unplausibel ist (bpm/s)
    public static let jumpPerSecond: Double = 30
    /// Pulsausfall im Stufentest, ab dem „Puls fehlt“ gilt (s)
    public static let missingSeconds: Double = 15
    /// „Pulsgurt prüfen“ bleibt so lange nach dem letzten Befund stehen (s)
    public static let holdSeconds: Double = 15
    /// so lange muss der Puls an der Schlagzahl kleben bzw. bei hoher Leistung zu tief sein (s)
    public static let implausibleHoldSeconds: Double = 60
    /// Abstand zur Schlagzahl bzw. ihrem Vielfachen, der als „klebt“ gilt (Schläge)
    public static let strokeLockTolerance = 3
    /// geprüfte Vielfache der Schlagzahl
    public static let strokeLockMultiples = [1, 2]
    /// unter dieser Schlagzahl (Pause, Ausrollen) keine Prüfung
    public static let strokeLockMinRate = 14
    /// hohe Leistung: Anteil der Schwelle
    public static let highPowerFraction = 0.9
    /// so lange muss die Leistung hoch sein, bevor ein tiefer Puls zählt (Puls läuft nach, s)
    public static let highPowerSettleSeconds: Double = 120
    /// „zu tief“: Anteil des Maximalpulses bzw. fester Wert ohne Maximalpuls
    public static let lowHeartRateFraction = 0.55
    public static let lowHeartRateAbsolute = 90

    /// Warum der Puls unplausibel wirkt
    public enum Implausibility: String, Codable, Sendable {
        /// Puls folgt der Schlagzahl (bzw. ihrem Doppelten)
        case strokeRateLock
        /// Puls unplausibel tief bei hoher Leistung
        case lowAtHighPower
    }

    /// Meldung „Pulsgurt prüfen“ zeigen
    public private(set) var strapCheck = false
    /// Meldung „Puls fehlt“ zeigen (nur im Stufentest)
    public private(set) var heartRateMissing = false
    /// Anzahl der Pulsausfälle > 15 s im Stufentest (für das Protokoll)
    public private(set) var gapCount = 0
    /// Puls wirkt unplausibel (bleibt bis `reset` stehen)
    public private(set) var implausible: Implausibility?

    private var overSince: Double?
    private var strapCheckUntil: Double?
    private var lastValue: (time: Double, bpm: Int)?
    private var lastValidTime: Double?
    private var watchStart: Double?
    private var lockSince: Double?
    private var highPowerSince: Double?
    private var lowSince: Double?

    public init() {}

    public static func == (a: Self, b: Self) -> Bool {
        a.strapCheck == b.strapCheck && a.heartRateMissing == b.heartRateMissing && a.gapCount == b.gapCount
            && a.implausible == b.implausible
    }

    /// - Parameters:
    ///   - time: Sekunden seit Start (monoton)
    ///   - heartRate: frischer Messwert (nil oder ≤ 0 = keiner)
    ///   - maxHR: Maximalpuls aus dem Profil (nil = unbekannt, dann nur die Sprungregel)
    ///   - watchMissing: ein Stufentest läuft (Stufe oder Pause zwischen den Stufen)
    ///   - strokeRate: aktuelle Schlagzahl (nil/0 = nicht am Rudern)
    ///   - power: aktuelle Leistung (W)
    ///   - thresholdW: Schwelle (W); nil = keine Prüfung „zu tief bei hoher Leistung“
    ///   - estimatedMaxHR: geschätzter Maximalpuls (Tanaka), wenn `maxHR` fehlt (nur für „zu tief“)
    public mutating func update(time: Double, heartRate: Int?, maxHR: Int?, watchMissing: Bool,
                                strokeRate: Int? = nil, power: Int? = nil, thresholdW: Double? = nil,
                                estimatedMaxHR: Int? = nil) {
        let bpm = heartRate.flatMap { $0 > 0 && $0 < 255 ? $0 : nil }
        checkPlausibility(time: time, bpm: bpm, strokeRate: strokeRate, power: power, thresholdW: thresholdW,
                          referenceMaxHR: (maxHR ?? 0) > 0 ? maxHR : estimatedMaxHR)
        if let bpm {
            // Sprung zwischen zwei frischen Werten
            if let last = lastValue, time > last.time, time - last.time <= 3 {
                let rate = Double(abs(bpm - last.bpm)) / max(time - last.time, 1)
                if rate > Self.jumpPerSecond { strapCheckUntil = time + Self.holdSeconds }
            }
            if lastValue == nil || time > lastValue!.time { lastValue = (time, bpm) }
            lastValidTime = time
            // dauerhaft über Maximalpuls + 8
            if let m = maxHR, m > 0, bpm > m + Self.implausibleMargin {
                if overSince == nil { overSince = time }
                if time - overSince! >= Self.implausibleSeconds { strapCheckUntil = time + Self.holdSeconds }
            } else {
                overSince = nil
            }
        }
        strapCheck = strapCheckUntil.map { time < $0 } ?? false

        if watchMissing {
            if watchStart == nil { watchStart = time }
            let since = max(lastValidTime ?? -.infinity, watchStart ?? time)
            let missing = bpm == nil && time - since > Self.missingSeconds
            if missing && !heartRateMissing { gapCount += 1 }
            heartRateMissing = missing
        } else {
            watchStart = nil
            heartRateMissing = false
        }
    }

    /// Neue Fahrt
    public mutating func reset() {
        self = HeartRateSafetyMonitor()
    }

    /// Puls klebt an der Schlagzahl bzw. ist bei hoher Leistung zu tief (je mindestens 60 s am Stück)
    private mutating func checkPlausibility(time: Double, bpm: Int?, strokeRate: Int?, power: Int?,
                                            thresholdW: Double?, referenceMaxHR: Int?) {
        guard implausible == nil else { return }
        if let bpm, let spm = strokeRate, spm >= Self.strokeLockMinRate,
           Self.strokeLockMultiples.contains(where: { abs(bpm - spm * $0) <= Self.strokeLockTolerance }) {
            if lockSince == nil { lockSince = time }
            if time - lockSince! >= Self.implausibleHoldSeconds { implausible = .strokeRateLock; return }
        } else {
            lockSince = nil
        }
        if let w = power, let t = thresholdW, t > 0, Double(w) >= Self.highPowerFraction * t {
            if highPowerSince == nil { highPowerSince = time }
            let limit = referenceMaxHR.map { Int((Double($0) * Self.lowHeartRateFraction).rounded()) }
                ?? Self.lowHeartRateAbsolute
            if let bpm, bpm < limit, time - highPowerSince! >= Self.highPowerSettleSeconds {
                if lowSince == nil { lowSince = time }
                if time - lowSince! >= Self.implausibleHoldSeconds { implausible = .lowAtHighPower }
            } else {
                lowSince = nil
            }
        } else {
            highPowerSince = nil
            lowSince = nil
        }
    }

    /// Prüfung einer gespeicherten Fahrt (auch älterer Fahrten ohne Markierung): dieselben Regeln über die Messpunkte
    public static func implausibility(samples: [WorkoutSample], maxHR: Int?, estimatedMaxHR: Int? = nil,
                                      thresholdW: Double? = nil) -> Implausibility? {
        var m = HeartRateSafetyMonitor()
        for s in samples.sorted(by: { $0.time < $1.time }) {
            m.update(time: s.time, heartRate: s.heartRate, maxHR: maxHR, watchMissing: false,
                     strokeRate: s.strokeRate, power: s.power, thresholdW: thresholdW, estimatedMaxHR: estimatedMaxHR)
            if let f = m.implausible { return f }
        }
        return nil
    }
}

extension ThresholdSeries {
    /// Längste Strecke ohne gültigen Puls im Fenster [a, b] (s); Lücken in der Zeitreihe zählen mit
    public func longestHeartRateGap(from a: Double, to b: Double) -> Double {
        guard b > a else { return 0 }
        var longest = 0.0
        var covered = a
        for s in segments where s.end > a && s.start < b {
            guard s.heartRate != nil else { continue }
            let start = max(s.start, a)
            if start > covered { longest = max(longest, start - covered) }
            covered = max(covered, min(s.end, b))
        }
        return max(longest, b - covered)
    }
}
