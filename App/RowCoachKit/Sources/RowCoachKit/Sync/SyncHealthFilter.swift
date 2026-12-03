import Foundation

/// Gesundheitsdaten bleiben aus der Synchronisation (Falk 03.12.2026; Apple App Review Guideline 5.1.3: keine
/// persönlichen Gesundheitsdaten in iCloud). Puls, Pulszonen, RR-Abstände, Pulsgurt und die aus dem Körpergewicht
/// geschätzte Aktivenergie bleiben auf dem Gerät, auf dem gerudert wurde; Apple Health gleicht sie selbst zwischen den
/// Geräten ab. Synchronisiert werden Strecke, Zeit, Distanz, Tempo, Schlagzahl, Leistung, Splits, Programm und die
/// Anstrengung (eigene Einschätzung).
public extension WorkoutRecord {
    /// Fassung für den Server: ohne Gesundheitsdaten
    func withoutHealthData() -> WorkoutRecord {
        var r = self
        r.samples = r.samples.map { s in
            var s = s
            s.heartRate = nil
            return s
        }
        r.splits = r.splits.map { s in
            var s = s
            s.averageHeartRate = nil
            return s
        }
        r.rrIntervals = nil
        r.heartRateUnreliable = nil
        r.summary.averageHeartRate = nil
        r.summary.maxHeartRate = nil
        r.summary.heartRateZoneSeconds = nil
        r.summary.activeCalories = nil
        r.header.device.heartRateSensorName = nil
        r.header.device.heartRateSource = nil
        r.planPhases = r.planPhases?.map { p in
            var p = p
            p.averageHeartRate = nil
            return p
        }
        return r
    }

    /// enthält noch Gesundheitsdaten (Prüfung vor dem Senden, Tests)
    var containsHealthData: Bool {
        samples.contains { $0.heartRate != nil } || splits.contains { $0.averageHeartRate != nil }
            || rrIntervals != nil || summary.averageHeartRate != nil || summary.maxHeartRate != nil
            || summary.heartRateZoneSeconds != nil || summary.activeCalories != nil
            || header.device.heartRateSensorName != nil || header.device.heartRateSource != nil
            || (planPhases ?? []).contains { $0.averageHeartRate != nil }
    }
}
