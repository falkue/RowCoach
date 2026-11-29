import Foundation

/// CSV-Dateien des Exports: Sekundenwerte je Fahrt und eine Übersicht (eine Zeile je Fahrt). UTF-8, Komma als
/// Trenner, Punkt als Dezimaltrenner, Kopfzeile mit Einheit im Spaltennamen (wie die JSON-Felder), Zeilenende LF.
/// Leere Zelle = Wert unbekannt.
public enum ExportCSV {
    public static let sampleColumns = ["timestamp", "time_s", "distance_m", "pace_s_per_500m", "power_w",
                                       "strokeRate_spm", "heartRate_bpm", "phaseIndex", "phaseKind"]

    public static let overviewColumns = [
        "id", "start", "end", "localDate", "origin", "courseTitle", "workoutPlanId", "workoutPlanName",
        "distance_m", "activeDuration_s", "totalDuration_s", "averagePace_s_per_500m", "averagePower_w", "maxPower_w",
        "averageStrokeRate_spm", "strokeCount", "averageHeartRate_bpm", "maxHeartRate_bpm", "activeEnergy_kcal",
        "machineCalories_kcal", "effortUser", "effortApp", "weightedPower_w", "intensityFactor", "loadPoints",
        "heartRateUnreliable", "interrupted", "completedCourse", "pauseCount", "sampleCount", "samplesFile",
    ]

    static func field(_ s: String) -> String {
        guard s.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return s }
        return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    static func num(_ x: Double?, _ digits: Int) -> String {
        guard let x, x.isFinite else { return "" }
        var s = String(format: "%.\(digits)f", x)
        if digits > 0 {
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s.removeLast() }
        }
        return s == "-0" ? "0" : s
    }

    static func int(_ x: Int?) -> String { x.map(String.init) ?? "" }

    /// Sekundenwerte einer Fahrt; Phase je Messpunkt aus `planPhases` (leer ohne Programm)
    public static func samples(_ r: WorkoutRecord, timeZone: TimeZone) -> String {
        let f = ExportBuilder.dateFormatter(timeZone)
        let phases = (r.planPhases ?? []).sorted { $0.startTime < $1.startTime }
        var out = sampleColumns.joined(separator: ",") + "\n"
        out.reserveCapacity(r.samples.count * 72)
        var p = 0
        for s in r.samples {
            while p + 1 < phases.count, s.time >= phases[p + 1].startTime { p += 1 }
            let phase = phases.isEmpty || s.time < phases[0].startTime ? nil : phases[p]
            let ts = f.string(from: r.header.startDate.addingTimeInterval(s.time))
            let hr = s.heartRate.flatMap { $0 > 0 ? $0 : nil }
            out += [ts, num(s.time, 2), num(s.distance, 1), s.pace > 0 ? num(s.pace, 2) : "", String(s.power),
                    String(s.strokeRate), int(hr), phase.map { String($0.index) } ?? "",
                    phase?.phaseKind.rawValue ?? ""].joined(separator: ",")
            out += "\n"
        }
        return out
    }

    /// Übersicht: eine Zeile je Fahrt
    public static func overview(_ workouts: [ExportWorkout], timeZone: TimeZone) -> String {
        let f = ExportBuilder.dateFormatter(timeZone)
        var out = overviewColumns.joined(separator: ",") + "\n"
        for w in workouts {
            let s = w.summary
            let row: [String] = [
                w.id, f.string(from: w.start), f.string(from: w.end), w.localDate, w.origin,
                field(w.course?.title ?? ""), field(w.workoutPlan?.id ?? ""), field(w.workoutPlan?.name ?? ""),
                num(s.distance_m, 1), num(s.activeDuration_s, 1), num(s.totalDuration_s, 1),
                num(s.averagePace_s_per_500m, 2), String(s.averagePower_w), String(s.maxPower_w),
                num(s.averageStrokeRate_spm, 1), String(s.strokeCount), int(s.averageHeartRate_bpm),
                int(s.maxHeartRate_bpm), String(s.activeEnergy_kcal), String(s.machineCalories_kcal),
                int(w.effort?.userRating), int(w.effort?.appEstimate), num(w.metrics?.weightedPower_w, 1),
                num(w.metrics?.intensityFactor, 3), num(w.metrics?.loadPoints, 1), String(w.heartRateUnreliable),
                String(w.interrupted), String(s.completedCourse), String(s.pauseCount), String(w.sampleCount),
                w.samplesFile ?? "",
            ]
            out += row.joined(separator: ",") + "\n"
        }
        return out
    }
}

/// Garmin Training Center XML (TCX v2) für Strava, Garmin Connect, TrainingPeaks: eine Runde, Messpunkte mit
/// Distanz, Puls, Schlagzahl (als Kadenz) und Watt (Erweiterung ActivityExtension v2). Ohne GPS (Indoor).
public enum ExportTCX {
    static func xml(_ s: String) -> String {
        var out = ""
        for c in s {
            switch c {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            default: out.append(c)
            }
        }
        return out
    }

    public static func document(_ r: WorkoutRecord, activeEnergyKcal: Int) -> String {
        let f = ExportBuilder.dateFormatter(TimeZone(identifier: "UTC") ?? .current)
        let s = r.summary
        let start = f.string(from: r.header.startDate)
        var o = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2" \
        xmlns:ns3="http://www.garmin.com/xmlschemas/ActivityExtension/v2" \
        xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
          <Activities>
            <Activity Sport="Other">
              <Id>\(start)</Id>
              <Lap StartTime="\(start)">
                <TotalTimeSeconds>\(ExportCSV.num(s.totalDuration, 1))</TotalTimeSeconds>
                <DistanceMeters>\(ExportCSV.num(s.distance, 1))</DistanceMeters>
                <Calories>\(max(activeEnergyKcal, 0))</Calories>

        """
        if let a = s.averageHeartRate, a > 0 { o += "        <AverageHeartRateBpm><Value>\(min(a, 255))</Value></AverageHeartRateBpm>\n" }
        if let m = s.maxHeartRate, m > 0 { o += "        <MaximumHeartRateBpm><Value>\(min(m, 255))</Value></MaximumHeartRateBpm>\n" }
        o += "        <Intensity>Active</Intensity>\n"
        if s.averageStrokeRate > 0 { o += "        <Cadence>\(min(Int(s.averageStrokeRate.rounded()), 254))</Cadence>\n" }
        o += "        <TriggerMethod>Manual</TriggerMethod>\n"
        if !r.samples.isEmpty {
            o += "        <Track>\n"
            var lastTime = -1.0
            for p in r.samples where p.time > lastTime {
                lastTime = p.time
                o += "          <Trackpoint><Time>\(f.string(from: r.header.startDate.addingTimeInterval(p.time)))</Time>"
                o += "<DistanceMeters>\(ExportCSV.num(p.distance, 1))</DistanceMeters>"
                if let hr = p.heartRate, hr > 0 { o += "<HeartRateBpm><Value>\(min(hr, 255))</Value></HeartRateBpm>" }
                o += "<Cadence>\(min(max(p.strokeRate, 0), 254))</Cadence>"
                o += "<Extensions><ns3:TPX>"
                if p.pace > 0 { o += "<ns3:Speed>\(ExportCSV.num(500 / p.pace, 3))</ns3:Speed>" }
                o += "<ns3:Watts>\(max(p.power, 0))</ns3:Watts></ns3:TPX></Extensions></Trackpoint>\n"
            }
            o += "        </Track>\n"
        }
        o += "        <Extensions><ns3:LX><ns3:AvgSpeed>\(ExportCSV.num(s.averageSpeed, 3))</ns3:AvgSpeed>"
        o += "<ns3:AvgWatts>\(max(s.averagePower, 0))</ns3:AvgWatts><ns3:MaxWatts>\(max(s.maxPower, 0))</ns3:MaxWatts>"
        o += "</ns3:LX></Extensions>\n"
        o += "      </Lap>\n"
        let title = [r.header.courseTitle, r.header.workoutPlanName].compactMap { $0 }.joined(separator: " · ")
        o += "      <Notes>\(xml("Indoor rowing (RowCoach)" + (title.isEmpty ? "" : ": " + title)))</Notes>\n"
        o += "    </Activity>\n  </Activities>\n</TrainingCenterDatabase>\n"
        return o
    }
}
