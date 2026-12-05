import Foundation

/// Ein Pulswert aus Apple Health (Zeitpunkt, Schläge pro Minute)
public struct HeartRatePoint: Equatable, Sendable {
    public var date: Date
    public var bpm: Int
    public init(date: Date, bpm: Int) {
        self.date = date
        self.bpm = bpm
    }
}

/// Ein Training in Apple Health als Kandidat für eine Fahrt (ohne HealthKit-Typen, damit testbar)
public struct HealthWorkoutCandidate: Equatable, Sendable {
    /// UUID des HKWorkout als Text
    public var id: String
    public var start: Date
    public var end: Date
    /// Metadaten HKMetadataKeyExternalUUID (nachgetragene Trainings tragen die Fahrt-ID)
    public var externalId: String?
    /// Metadaten "RowCoachWorkoutId" (falls vorhanden)
    public var recordId: String?
    public init(id: String, start: Date, end: Date, externalId: String? = nil, recordId: String? = nil) {
        self.id = id
        self.start = start
        self.end = end
        self.externalId = externalId
        self.recordId = recordId
    }
}

public enum HealthWorkoutMatcher {
    /// Höchste erlaubte Abweichung des Starts (s)
    public static let maxStartOffset: TimeInterval = 120

    /// Das Training in Health, das zu dieser Fahrt gehört:
    /// 1. ein Kandidat mit externalId == record.id.uuidString oder recordId == record.id.uuidString (erster Treffer);
    /// 2. sonst Kandidaten mit |start - record.header.startDate| <= maxStartOffset, deren Zeitraum sich mit dem der
    ///    Fahrt [header.startDate, header.endDate] um mindestens 50 % der kürzeren Dauer überschneidet
    ///    (Dauer 0 → nur die Startbedingung gilt); davon der mit der kleinsten Startabweichung.
    /// Ist header.endDate <= header.startDate, gilt als Ende startDate + summary.totalDuration.
    public static func bestMatch(for record: WorkoutRecord, in candidates: [HealthWorkoutCandidate]) -> HealthWorkoutCandidate? {
        let uuid = record.id.uuidString
        for c in candidates {
            if c.externalId == uuid || c.recordId == uuid { return c }
        }
        let start = record.header.startDate
        let end = record.header.endDate > start ? record.header.endDate : start + record.summary.totalDuration
        let rideDuration = max(end.timeIntervalSince(start), 0)
        var best: HealthWorkoutCandidate? = nil
        var bestOffset: TimeInterval = .infinity
        for c in candidates {
            let offset = abs(c.start.timeIntervalSince(start))
            if offset > maxStartOffset { continue }
            let candDuration = max(c.end.timeIntervalSince(c.start), 0)
            let shorter = min(candDuration, rideDuration)
            if shorter > 0 {
                let overlapStart = max(c.start, start)
                let overlapEnd = min(c.end, end)
                let overlap = overlapEnd.timeIntervalSince(overlapStart)
                if overlap < 0.5 * shorter { continue }
            }
            if offset < bestOffset {
                bestOffset = offset
                best = c
            }
        }
        return best
    }
}

public extension WorkoutRecord {
    /// Fahrt ohne Puls, die aus Apple Health ergänzt werden könnte: kein Sample mit Puls, kein Durchschnittspuls
    /// und keine Demo-Fahrt
    var needsHeartRateFromHealth: Bool {
        !isDemo && samples.allSatisfy { $0.heartRate == nil } && summary.averageHeartRate == nil
    }

    /// Puls aus Apple Health einsetzen und alle Pulswerte neu berechnen. Jedes Sample bekommt den zeitlich nächsten
    /// Punkt (Zeitpunkt des Samples = header.startDate + sample.time), wenn er höchstens `tolerance` s entfernt ist
    /// und bpm > 0. Liefert nil, wenn danach kein einziges Sample einen Puls hat.
    func mergingHeartRates(_ points: [HeartRatePoint], zones: HeartRateZones?,
                           tolerance: TimeInterval = 5) -> WorkoutRecord? {
        var r = self
        let valid = points.filter { $0.bpm > 0 }.sorted { $0.date < $1.date }
        let startTime = r.header.startDate.timeIntervalSince1970
        if !valid.isEmpty {
            for i in r.samples.indices {
                guard r.samples[i].heartRate == nil else { continue }
                let t = startTime + r.samples[i].time
                var lo = 0, hi = valid.count
                while lo < hi {
                    let mid = (lo + hi) / 2
                    if valid[mid].date.timeIntervalSince1970 < t { lo = mid + 1 } else { hi = mid }
                }
                var bestIdx: Int? = nil
                var bestDist = tolerance + 1
                for j in [lo - 1, lo] where j >= 0 && j < valid.count {
                    let d = abs(valid[j].date.timeIntervalSince1970 - t)
                    if d <= tolerance && d < bestDist {
                        bestDist = d
                        bestIdx = j
                    }
                }
                if let j = bestIdx {
                    r.samples[i].heartRate = valid[j].bpm
                }
            }
        }
        guard r.samples.contains(where: { $0.heartRate != nil }) else { return nil }

        let hrs = r.samples.compactMap(\.heartRate)
        r.summary.averageHeartRate = Int((Double(hrs.reduce(0, +)) / Double(hrs.count)).rounded())
        r.summary.maxHeartRate = hrs.max()
        r.summary.heartRateZoneSeconds = zones?.secondsPerZone(r.samples)

        let oldSplits = r.splits
        r.splits = r.splits.enumerated().map { i, split in
            var split = split
            let lower = i == 0 ? 0.0 : oldSplits[i - 1].endDistance
            let values = r.samples.filter { s in
                guard s.heartRate != nil else { return false }
                return i == 0 ? (s.distance >= lower && s.distance <= split.endDistance)
                              : (s.distance > lower && s.distance <= split.endDistance)
            }.compactMap(\.heartRate)
            split.averageHeartRate = values.isEmpty ? nil
                : Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
            return split
        }

        if let phases = r.planPhases {
            r.planPhases = phases.map { phase in
                var phase = phase
                let values = r.samples.filter { s in
                    s.heartRate != nil && s.time >= phase.startTime && s.time < phase.endTime
                }.compactMap(\.heartRate)
                phase.averageHeartRate = values.isEmpty ? nil
                    : Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
                return phase
            }
        }

        r.header.device.heartRateSource = "health"
        return r
    }
}
