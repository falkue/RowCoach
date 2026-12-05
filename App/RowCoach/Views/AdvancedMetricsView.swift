import SwiftUI
import Charts
import SwiftData
import RowCoachKit

// „Kennzahlen“ einer Fahrt (design/metriken/v3/a1-grundlage-*.png, a2-intervalle-*.png; Begründungen in
// docs/design/metriken-ux-review.md, -medizin-review.md, -sport-review.md). Oben die Hauptaussage als Satz, darunter
// drei Kacheln je Fahrtyp: gleichmässig (Belastungspunkte, Leistung je Herzschlag, Puls-Drift, Diagramm Leistung und
// Puls, Intensität, mehr Kennzahlen) bzw. Intervalle (Belastungspunkte, Leistungsabfall, Erholungspuls, Tabelle je
// Wiederholung, dieselbe Einheit die letzten 3 Male). Jede fehlende Kennzahl nennt ihren Grund. Rechnen:
// RowCoachKit/Metrics (AdvancedMetrics, MetricsTrend, MetricsPresentation); frühere Fahrten aus `MetricsDigestStore`.

/// Alles, was die Ansicht zeigt (einmal im Hintergrund gerechnet)
struct RideMetricsModel: Sendable {
    var metrics: AdvancedMetricsResult
    var threshold: Double?
    var baseline: EfficiencyBaseline?
    /// Ampel je Belastungsphase (Index der Phase im Programm)
    var lights: [Int: IntervalResult]
    /// frühere Fahrten derselben Einheit, älteste zuerst (höchstens 2)
    var intervalHistory: [IntervalHistoryEntry]
    var recoveryMean: Double?
    var headline: RideHeadline
    var detail: RideHeadlineDetail?
    /// Intensität nach Puls (nur bei Einheiten, die nach Puls gesteuert werden)
    var heartRateAreas: IntensityAreas?
    var zonesApproximate: Bool
    var heartRateOff: Bool
    /// Puls dieser Fahrt unplausibel (`WorkoutRecord.heartRateIsUnreliable`): Puls-Kennzahlen ausgeblendet
    var heartRateUnreliable: Bool

    /// Keine Puls-Werte zeigen (ausgeschaltet oder unplausibel)
    var hidesHeartRate: Bool { heartRateOff || heartRateUnreliable }

    static func make(record: WorkoutRecord, plan: WorkoutPlan?, threshold: Double?, zones: HeartRateZones,
                     zonesApproximate: Bool, history: [RideMetricsDigest], best2k: Double,
                     heartRateOff: Bool, heartRateUnreliable: Bool) -> RideMetricsModel {
        var m = AdvancedMetrics.compute(record: record, threshold: threshold, zones: zones, plan: plan)
        var own = RideMetricsDigest(record: record, zones: zones, plan: plan)
        var hist = history.filter { $0.id != record.id }
        if heartRateOff {
            m = m.withoutHeartRate()
            own = own.withoutHeartRate()
            hist = hist.map { $0.withoutHeartRate() }
        } else if heartRateUnreliable {
            // nur diese Fahrt; frühere Fahrten mit plausiblem Puls bleiben der eigene Schnitt
            m = m.withoutHeartRate(reason: .heartRateUnreliable)
            own = own.withoutHeartRate()
        }
        let baseline = MetricsTrend.efficiencyBaseline(of: own, history: hist) { _ in threshold }
        let rows = IntervalEvaluation.evaluate(record: record, plan: plan, best2k: best2k).filter { $0.kind == .work }
        let lights = Dictionary(rows.map { ($0.index, $0) }, uniquingKeysWith: { a, _ in a })
        let reps = m.intervals.value?.reps ?? []
        let withTarget = reps.filter { (lights[$0.index]?.overallLight ?? .none) != .none }
        let inTarget = withTarget.filter { lights[$0.index]?.overallLight == .green }
        var history: [IntervalHistoryEntry] = []
        if let id = record.header.workoutPlanId, m.intervals.value != nil {
            history = IntervalAnalysis.history(planId: id, before: record.header.startDate, digests: hist, limit: 2)
                .reversed()
        }
        let change: Double? = m.intervals.value.flatMap { iv in history.last.map { iv.meanPower - $0.meanPower } }
        var recoveryMean: Double?
        if let r = m.recovery.value {
            recoveryMean = MetricsTrend.recoveryBaseline(before: record.header.startDate,
                                                         passive: r.meanPassiveDrop != nil, excluding: record.id,
                                                         digests: hist)?.mean
        }
        let head = RideHeadlines.make(RideHeadlineInput(metrics: m, planIsEasy: plan?.isEasy ?? false,
                                                        efficiencyDeviation: baseline?.deviationPercent,
                                                        repsWithTarget: withTarget.count, repsInTarget: inTarget.count,
                                                        intervalChangeWatts: change))
        let hrAreas = plan?.isHeartRateLed == true
            ? m.heartRateZoneSeconds.value.flatMap { IntensityAreas.fromHeartRateZones($0) } : nil
        return RideMetricsModel(metrics: m, threshold: threshold, baseline: baseline, lights: lights,
                                intervalHistory: history, recoveryMean: recoveryMean, headline: head.headline,
                                detail: head.detail, heartRateAreas: hrAreas, zonesApproximate: zonesApproximate,
                                heartRateOff: heartRateOff, heartRateUnreliable: heartRateUnreliable && !heartRateOff)
    }
}

struct AdvancedMetricsView: View {
    let record: WorkoutRecord

    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(MetricsSettings.heartRateOffKey) private var heartRateOff = false
    @AppStorage(TrainingSettings.best2kKey) private var best2k = PaceTargets.defaultBest2k
    @State private var model: RideMetricsModel?
    @State private var info: MetricInfo?
    @State private var refreshed = false
    private let store = MetricsDigestStore.shared

    init(record: WorkoutRecord) {
        self.record = record
    }

    private struct TaskKey: Equatable {
        var heartRateOff: Bool
        var revision: Int
    }

    private var plan: WorkoutPlan? { record.header.workoutPlanId.flatMap { PlanLibrary.plan(id: $0) } }
    private var layout: MetricsLayout { MetricsLayout(sizeClass: sizeClass, typeSize: typeSize) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                MetricsHeader(kicker: kicker, title: title, subtitle: subtitle, isExample: record.isDemo)
                    .padding(.bottom, DS.Space.xs)
                if let model {
                    if model.metrics.kind == .intervals {
                        IntervalMetricsContent(record: record, model: model, layout: layout, info: $info)
                    } else {
                        SteadyMetricsContent(record: record, model: model, plan: plan, layout: layout, info: $info)
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 200)
                }
                MetricsSafetyFooter()
            }
            .padding(DS.Space.margin(compact: !layout.wide))
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .dsPageBackground()
        .environment(\.colorScheme, .dark)
        .navigationTitle(Text("Kennzahlen"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.bg, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { info = .safety } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel(Text("Hinweise zu den Kennzahlen"))
            }
        }
        .sheet(item: $info) { MetricInfoSheet(info: $0) }
        .task(id: TaskKey(heartRateOff: heartRateOff, revision: store.revision)) { await compute() }
    }

    // MARK: Kopf

    private var kicker: String {
        if (record.planPhases ?? []).filter({ $0.phaseKind == .work }).count >= 2, model?.metrics.kind != .steady {
            return String(localized: "Intervalle")
        }
        if let plan { return plan.isEasy ? String(localized: "Grundlage") : String(localized: "Training") }
        return String(localized: "Frei rudern")
    }

    private var title: String {
        if let id = record.header.workoutPlanId {
            return PlanLibrary.plan(id: id)?.name ?? record.header.workoutPlanName ?? id
        }
        let minStr = MetricsFormat.integer(record.summary.activeDuration / 60)
        return String(localized: "Frei rudern, \(minStr) min")
    }

    private var subtitle: String {
        let s = record.summary
        var parts = [record.header.startDate.formatted(.dateTime.weekday(.wide).day().month(.wide))]
        if let c = record.header.courseTitle { parts.append(CourseText.localized(c)) }
        parts.append(Format.distance(s.distance))
        if s.averagePower > 0 {
            let wattStr = "\(s.averagePower)"
            let paceStr = Format.pace(s.averagePace)
            parts.append(String(localized: "Ø \(wattStr) W (\(paceStr) /500 m)"))
        }
        if !heartRateOff, model?.hidesHeartRate != true, let hr = s.averageHeartRate {
            let hrStr = "\(hr)"
            parts.append(String(localized: "Puls Ø \(hrStr)"))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: Rechnen

    private func compute() async {
        let rec = record
        let p = plan
        let t = ThresholdStore.shared.profile.thresholdW
        let z = ThresholdSettings.zones()
        let approx = TrainingZones.heartZonesAreApproximate(source: z.source, heart: ThresholdStore.shared.heart)
        let hist = store.all
        let b = best2k
        let off = heartRateOff
        let heart = ThresholdStore.shared.heart
        let unreliable = rec.heartRateIsUnreliable(maxHR: heart.isMaxHRKnown ? heart.maxHR : nil,
                                                   estimatedMaxHR: heart.isMaxHRKnown ? nil : heart.maxHR,
                                                   thresholdW: t)
        let result = await Task.detached(priority: .userInitiated) {
            RideMetricsModel.make(record: rec, plan: p, threshold: t, zones: z.zones, zonesApproximate: approx,
                                  history: hist, best2k: b, heartRateOff: off, heartRateUnreliable: unreliable)
        }.value
        model = result
        if !refreshed {
            refreshed = true
            // frühere Fahrten (eigener Schnitt, dieselbe Einheit) einmal nachladen; danach rechnet task(id:) neu
            await store.refresh(container: context.container)
        }
    }
}

// MARK: - Hauptaussage als Text

enum RideHeadlineText {
    static func main(_ h: RideHeadline) -> String {
        switch h {
        case .easyAsPlannedSteady:
            return String(localized: "Lockere Grundlage wie geplant: der Puls blieb bei gleicher Leistung fast flach.")
        case .steady:
            return String(localized: "Gleichmässig gerudert: der Puls blieb bei gleicher Leistung fast flach.")
        case .slightDrift(let p):
            let driftStr = MetricsFormat.decimal(p)
            return String(localized: "Der Puls stieg bei gleicher Leistung in der 2. Hälfte etwas an (\(driftStr) %).")
        case .strongDrift(let p):
            let driftStr = MetricsFormat.decimal(p)
            return String(localized: "Dein Puls ist in der 2. Hälfte deutlich gestiegen (\(driftStr) %).")
        case .intensity(let band, let i):
            let shareStr = MetricsFormat.percentNumber(i)
            switch band {
            case .recovery, .endurance:
                return String(localized: "Lockere Fahrt bei \(shareStr) % deiner Schwelle.")
            case .tempo:
                return String(localized: "Zügige Fahrt bei \(shareStr) % deiner Schwelle.")
            case .threshold:
                return String(localized: "Fahrt an der Schwelle: \(shareStr) %.")
            case .aboveThreshold, .maximal:
                return String(localized: "Harte Fahrt über der Schwelle: \(shareStr) %.")
            }
        case .noThreshold:
            return String(localized: "Ohne Schwelle fehlen Belastungspunkte und Intensität – du kannst sie unter Einstellungen → Schwelle & Zonen setzen.")
        case .tooShort:
            return String(localized: "Für die meisten Kennzahlen war die Fahrt zu kurz (ab 5 Minuten Ruderzeit).")
        case .intervalsAllInTarget(let n):
            let numStr = "\(n)"
            return String(localized: "Alle \(numStr) Wiederholungen im Ziel.")
        case .intervalsAllInTargetStronger(let n, let w):
            let numStr = "\(n)"
            let wattStr = MetricsFormat.integer(w)
            return String(localized: "Alle \(numStr) Wiederholungen im Ziel – und im Schnitt \(wattStr) W stärker als beim letzten Mal.")
        case .intervalsSomeInTarget(let k, let n):
            let hitStr = "\(k)"
            let numStr = "\(n)"
            return String(localized: "\(hitStr) von \(numStr) Wiederholungen im Ziel.")
        case .intervals(let n, let w):
            let numStr = "\(n)"
            let wattStr = MetricsFormat.integer(w)
            return String(localized: "\(numStr) Wiederholungen mit im Schnitt \(wattStr) W.")
        }
    }

    static func detail(_ d: RideHeadlineDetail) -> String {
        switch d {
        case .efficiencyBetter(let e):
            let diffStr = MetricsFormat.integer(e)
            return String(localized: "Leistung je Herzschlag \(diffStr) % besser als in deinen letzten ähnlichen Fahrten.")
        case .efficiencyUsual:
            return String(localized: "Leistung je Herzschlag wie in deinen letzten ähnlichen Fahrten.")
        case .efficiencyWorse(let e):
            let diffStr = MetricsFormat.integer(abs(e))
            return String(localized: "Leistung je Herzschlag \(diffStr) % unter deinem Schnitt – Hitze, wenig Schlaf oder ein Infekt können das erklären.")
        case .driftReasons:
            return String(localized: "Häufige Gründe: Tempo für heute zu hoch, warmer Raum, zu wenig getrunken, müde. Versuch es beim nächsten Mal etwas ruhiger.")
        case .load(let l):
            let loadStr = MetricsFormat.integer(l)
            return String(localized: "\(loadStr) Belastungspunkte – eine Stunde an der Schwelle sind 100.")
        case .intervalsVersusLast(let w):
            let wattStr = MetricsFormat.integer(abs(w))
            if w >= 0.5 { return String(localized: "Im Schnitt \(wattStr) W stärker als beim letzten Mal.") }
            if w <= -0.5 { return String(localized: "Im Schnitt \(wattStr) W schwächer als beim letzten Mal.") }
            return String(localized: "Gleich stark wie beim letzten Mal.")
        case .fadeHigh(let f):
            let fadeStr = MetricsFormat.decimal(f)
            return String(localized: "Die Leistung fiel von der ersten zur letzten Wiederholung um \(fadeStr) % – beim nächsten Mal etwas ruhiger beginnen.")
        case .fadeLow(let f):
            if f <= 0 { return String(localized: "Gleichmässig eingeteilt: die letzte Wiederholung war so stark wie die erste.") }
            let fadeStr = MetricsFormat.decimal(f)
            return String(localized: "Gleichmässig eingeteilt: die Leistung fiel nur um \(fadeStr) %.")
        }
    }

    /// Bereich nach Intensität (Anteil der Schwelle), Grenzen wie die Intensitätsbereiche (75 % / 102 %)
    static func area(intensity i: Double) -> String {
        if i < 0.75 { return String(localized: "locker") }
        return i <= 1.02 ? String(localized: "mittel") : String(localized: "hart")
    }
}

// MARK: - Gemeinsame Kachel: Belastungspunkte

private struct LoadTile: View {
    let model: RideMetricsModel
    let activeSeconds: Double
    var onInfo: () -> Void

    var body: some View {
        let m = model.metrics
        let title = String(localized: "Belastungspunkte")
        if let l = m.loadPoints.value, let i = m.intensity.value {
            MetricsTile(title: title, value: MetricsFormat.integer(l), note: note(intensity: i),
                        chip: MetricsChip(RideHeadlineText.area(intensity: i), kind: .info), onInfo: onInfo)
        } else {
            MetricsTile(title: title, value: "–",
                        note: MetricsText.notComputed(title, m.loadPoints.reason ?? .tooShort), onInfo: onInfo)
        }
    }

    private func note(intensity i: Double) -> String {
        if let iv = model.metrics.intervals.value, let t = model.threshold, t > 0, iv.meanPower > 0 {
            let shareStr = MetricsFormat.percentNumber(iv.meanPower / t)
            return String(localized: "Wiederholungen bei \(shareStr) % deiner Schwelle, dazu Ein- und Ausrudern. Eine Stunde an der Schwelle = 100.")
        }
        let minStr = MetricsFormat.integer(activeSeconds / 60)
        let shareStr = MetricsFormat.percentNumber(i)
        return String(localized: "\(minStr) min bei \(shareStr) % deiner Schwelle. Eine Stunde an der Schwelle = 100.")
    }
}

// MARK: - Gleichmässige Fahrt

private struct SteadyMetricsContent: View {
    let record: WorkoutRecord
    let model: RideMetricsModel
    let plan: WorkoutPlan?
    let layout: MetricsLayout
    @Binding var info: MetricInfo?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MetricsLeadCard(text: RideHeadlineText.main(model.headline),
                            detail: model.detail.map { RideHeadlineText.detail($0) })
            if model.heartRateUnreliable {
                MetricsNote(text: MetricsText.unreliableNote)
            }
            MetricsColumns(columns: layout.columns(3)) {
                LoadTile(model: model, activeSeconds: model.metrics.activeSeconds) { info = .load }
                EfficiencyTile(model: model) { info = .workPerHeartbeat }
                DriftTile(model: model) { info = .decoupling }
            }
            PowerHeartRateCard(model: model)
            MetricsColumns(columns: layout.columns(2)) {
                IntensityCard(model: model, plan: plan) { info = .intensity }
                SteadyMoreCard(record: record, model: model)
            }
        }
    }
}

private struct EfficiencyTile: View {
    let model: RideMetricsModel
    var onInfo: () -> Void

    var body: some View {
        let m = model.metrics
        let title = String(localized: "Leistung je Herzschlag")
        if let b = model.baseline, let j = m.workPerHeartbeat.value {
            let jouleStr = MetricsFormat.integer(j)
            let rideCountStr = "\(b.rides)"
            let meanStr = MetricsFormat.integer(b.meanWorkPerHeartbeat)
            MetricsTile(title: title, value: MetricsFormat.signed(b.deviationPercent), unit: "%",
                        note: String(localized: "\(jouleStr) Joule je Schlag · dein Schnitt aus \(rideCountStr) ähnlichen Fahrten: \(meanStr) J"),
                        chip: chip(b.deviationPercent), onInfo: onInfo)
        } else if let j = m.workPerHeartbeat.value {
            MetricsTile(title: title, value: MetricsFormat.integer(j), unit: "J",
                        note: m.isAerobicComparable
                            ? String(localized: "Joule je Schlag. Noch unsicher: dein Schnitt braucht mindestens 3 ähnliche Fahrten aus den letzten 90 Tagen.")
                            : String(localized: "Joule je Schlag. Verglichen werden nur gleichmässige, lockere Fahrten ab 20 Minuten."),
                        chip: MetricsChip(String(localized: "noch kein Vergleich"), kind: .na), onInfo: onInfo)
        } else {
            MetricsTile(title: title, value: "–",
                        note: MetricsText.notComputed(title, m.workPerHeartbeat.reason ?? .noHeartRate), onInfo: onInfo)
        }
    }

    private func chip(_ e: Double) -> MetricsChip {
        switch MetricBands.efficiencyChange(e) {
        case .better: return MetricsChip(String(localized: "besser als üblich"), kind: .ok)
        case .usual: return MetricsChip(String(localized: "wie üblich"), kind: .info)
        case .worse: return MetricsChip(String(localized: "unter deinem Schnitt"), kind: .info)
        }
    }
}

private struct DriftTile: View {
    let model: RideMetricsModel
    var onInfo: () -> Void

    var body: some View {
        let title = String(localized: "Puls-Drift")
        if let d = model.metrics.decoupling.value {
            let startStr = MetricsFormat.integer(d.startTime / 60)
            MetricsTile(title: title, value: MetricsFormat.decimal(d.percent), unit: "%",
                        note: String(localized: "So viel stieg der Puls bei gleicher Leistung von der 1. zur 2. Hälfte (ab Minute \(startStr))."),
                        chip: chip(d.percent), onInfo: onInfo)
        } else {
            MetricsTile(title: title, value: "–",
                        note: MetricsText.notComputed(title, model.metrics.decoupling.reason ?? .tooShort),
                        onInfo: onInfo)
        }
    }

    private func chip(_ p: Double) -> MetricsChip {
        switch MetricBands.decoupling(p) {
        case .good: return MetricsChip(String(localized: "gut · unter 5 %"), kind: .ok)
        case .moderate: return MetricsChip(String(localized: "mittel · 5–10 %"), kind: .info)
        case .notice: return MetricsChip(String(localized: "deutlich gestiegen"), kind: .warn)
        }
    }
}

/// Leistung (weiss, Achse links) und Puls (rosé, Achse rechts) je Minute; Einrudern grau hinterlegt, Mitte des
/// ausgewerteten Teils gestrichelt
private struct PowerHeartRateCard: View {
    let model: RideMetricsModel
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 220

    private var points: [MinuteStrokePoint] { model.metrics.strokes.value?.perMinute ?? [] }
    private var showHR: Bool { !model.hidesHeartRate && points.contains { $0.heartRate != nil } }
    private var decoupling: DecouplingResult? { model.metrics.decoupling.value }

    var body: some View {
        if points.count >= 3 {
            MetricsCard(String(localized: "Leistung und Puls"), footnote: footnote) {
                legend
                PowerHeartRateChart(points: points, decoupling: decoupling, showHR: showHR)
                    .frame(height: chartHeight)
            }
        }
    }

    private var footnote: String {
        guard let d = decoupling else { return String(localized: "Ein Punkt je Minute Ruderzeit, ohne Pausen.") }
        let startStr = MetricsFormat.integer(d.startTime / 60)
        return String(localized: "Ausgewertet ab Minute \(startStr), ohne Pausen. Bleibt die rosa Linie flach, während die weisse gleich bleibt, hält deine Grundlage.")
    }

    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DS.Space.m) { legendItems }
            VStack(alignment: .leading, spacing: 4) { legendItems }
        }
        .font(.subheadline)
        .foregroundStyle(Theme.text2)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var legendItems: some View {
        LegendSwatch(color: Theme.powerLine, text: String(localized: "Leistung (W)"))
        if showHR { LegendSwatch(color: Theme.heartRateLine, text: String(localized: "Puls (Schläge/min)")) }
        if decoupling != nil { Text("gestrichelt: Mitte des ausgewerteten Teils") }
    }
}

struct LegendSwatch: View {
    let color: Color
    let text: String
    var dashed = false

    var body: some View {
        HStack(spacing: 6) {
            Capsule().fill(color).frame(width: 16, height: 3).opacity(dashed ? 0.7 : 1)
            Text(text)
        }
    }
}

private struct PowerHeartRateChart: View {
    let points: [MinuteStrokePoint]
    let decoupling: DecouplingResult?
    let showHR: Bool

    private var powerMax: Double { max((points.map(\.power).max() ?? 100) * 1.25, 50) }
    private var hrValues: [Double] { points.compactMap(\.heartRate) }
    private var hrLow: Double { ((hrValues.min() ?? 80) - 10).rounded(.down) }
    private var hrHigh: Double { max((hrValues.max() ?? 160) + 10, hrLow + 20).rounded(.up) }
    private var xMax: Double { ((points.last?.time ?? 0) + 60) / 60 }

    private func scaled(_ hr: Double) -> Double { (hr - hrLow) / (hrHigh - hrLow) * powerMax }
    private func unscaled(_ y: Double) -> Double { y / powerMax * (hrHigh - hrLow) + hrLow }

    private var powerTicks: [Double] {
        let step = max((powerMax / 3 / 20).rounded() * 20, 20)
        return stride(from: step, to: powerMax, by: step).map { $0 }
    }

    private var hrTicks: [Double] {
        guard showHR else { return [] }
        let step = max(((hrHigh - hrLow) / 3 / 10).rounded() * 10, 10)
        let first = (hrLow / step).rounded(.up) * step
        return stride(from: first, through: hrHigh, by: step).map { scaled($0) }
    }

    var body: some View {
        Chart {
            if let d = decoupling {
                RectangleMark(xStart: .value("Start", 0), xEnd: .value("Ende Einrudern", d.startTime / 60),
                              yStart: .value("unten", 0), yEnd: .value("oben", powerMax))
                    .foregroundStyle(Color.white.opacity(0.05))
                    .annotation(position: .overlay, alignment: .top) {
                        Text("Einrudern").font(.caption).foregroundStyle(Theme.text3)
                    }
                RuleMark(x: .value("Mitte", d.midTime / 60))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    .foregroundStyle(Theme.text3)
            }
            ForEach(points) { p in
                LineMark(x: .value("Minute", (p.time + 30) / 60), y: .value("Leistung", p.power),
                         series: .value("Reihe", "power"))
                    .foregroundStyle(Theme.powerLine)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    .interpolationMethod(.monotone)
            }
            if showHR {
                ForEach(points.filter { $0.heartRate != nil }) { p in
                    LineMark(x: .value("Minute", (p.time + 30) / 60), y: .value("Puls", scaled(p.heartRate ?? 0)),
                             series: .value("Reihe", "hr"))
                        .foregroundStyle(Theme.heartRateLine)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .interpolationMethod(.monotone)
                }
            }
        }
        .chartYScale(domain: 0...powerMax)
        .chartXScale(domain: 0...xMax)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel {
                    if let m = v.as(Double.self) { Text(verbatim: "\(MetricsFormat.integer(m)) min") }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: powerTicks) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel {
                    if let w = v.as(Double.self) {
                        Text(verbatim: "\(MetricsFormat.integer(w)) W").foregroundStyle(Theme.powerLine)
                    }
                }
            }
            AxisMarks(position: .trailing, values: hrTicks) { v in
                AxisValueLabel {
                    if let y = v.as(Double.self) {
                        Text(verbatim: "\(MetricsFormat.integer(unscaled(y)))/min").foregroundStyle(Theme.heartRateLine)
                    }
                }
            }
        }
        .accessibilityChartDescriptor(descriptor)
    }

    private var descriptor: SimpleChartDescriptor {
        let labels = points.map { MetricsFormat.integer(($0.time + 30) / 60) }
        var series = [SimpleChartDescriptor.Series(name: String(localized: "Leistung (W)"),
                                                   values: zip(labels, points.map(\.power)).map { (label: $0, value: $1) })]
        if showHR {
            series.append(SimpleChartDescriptor.Series(name: String(localized: "Puls (Schläge/min)"),
                                                       values: zip(labels, points.map { $0.heartRate ?? 0 }).map { (label: $0, value: $1) }))
        }
        return SimpleChartDescriptor(title: String(localized: "Leistung und Puls"),
                                     summary: String(localized: "Leistung und Puls je Minute Ruderzeit."),
                                     xTitle: String(localized: "Minute"), yTitle: String(localized: "Wert"),
                                     series: series)
    }
}

private struct IntensityCard: View {
    let model: RideMetricsModel
    let plan: WorkoutPlan?
    var onInfo: () -> Void

    var body: some View {
        let m = model.metrics
        if let a = model.heartRateAreas {
            MetricsCard(String(localized: "Intensität nach Puls"), footnote: hrNote(a), onInfo: onInfo) {
                IntensityAreasBar(areas: a)
            }
        } else if let a = m.intensityAreas.value {
            MetricsCard(String(localized: "Intensität nach Leistung"), footnote: powerNote(a), onInfo: onInfo) {
                IntensityAreasBar(areas: a)
            }
        } else {
            let name = String(localized: "Intensität")
            MetricsCard(name, onInfo: onInfo) {
                MetricsNote(text: MetricsText.notComputed(name, m.intensityAreas.reason ?? .noThreshold))
            }
        }
    }

    private func hrNote(_ a: IntensityAreas) -> String {
        let shareStr = MetricsFormat.percentNumber(a.shares?.easy ?? 0)
        var text = String(localized: "Die Einheit wird nach Puls gesteuert, deshalb zählt hier der Puls: \(shareStr) % der Zeit locker (Zone 1–2).")
        if model.zonesApproximate {
            text += " " + String(localized: "Pulszonen ungefähr: dein Maximalpuls ist geschätzt.")
        }
        return text
    }

    private func powerNote(_ a: IntensityAreas) -> String {
        let shareStr = MetricsFormat.percentNumber(a.shares?.easy ?? 0)
        var text = String(localized: "\(shareStr) % der Zeit locker (unter 75 % deiner Schwelle).")
        if plan?.isHeartRateLed == true {
            text += " " + String(localized: "Ohne Puls zählt hier die Leistung.")
        }
        return text
    }
}

private struct SteadyMoreCard: View {
    let record: WorkoutRecord
    let model: RideMetricsModel

    var body: some View {
        let m = model.metrics
        let s = record.summary
        MetricsCard(String(localized: "Mehr Kennzahlen")) {
            VStack(alignment: .leading, spacing: 0) {
                if s.averageStrokeRate > 0 {
                    let spmStr = MetricsFormat.integer(s.averageStrokeRate)
                    let paceStr = Format.pace(s.averagePace)
                    MetricsRow(label: String(localized: "Schlagzahl und Tempo"),
                               value: String(localized: "\(spmStr)/min · \(paceStr) /500 m"))
                    MetricsDivider()
                }
                if let v = m.variability.value {
                    MetricsRow(label: String(localized: "Gleichmässigkeit"), value: steadiness(v))
                    MetricsDivider()
                }
                if let p = m.pacing.value {
                    MetricsRow(label: String(localized: "Einteilung"), value: pacing(p))
                    MetricsDivider()
                }
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(notes, id: \.self) { MetricsNote(text: $0) }
                }
                .padding(.top, DS.Space.s)
            }
        }
    }

    private var notes: [String] {
        let m = model.metrics
        var out: [String] = []
        if let r = m.recovery.reason { out.append(MetricsText.notComputed(String(localized: "Erholungspuls"), r)) }
        if let r = m.pacing.reason, r != .structuredWorkout {
            out.append(MetricsText.notComputed(String(localized: "Einteilung"), r))
        }
        if let r = m.variability.reason { out.append(MetricsText.notComputed(String(localized: "Gleichmässigkeit"), r)) }
        return out
    }

    private func steadiness(_ v: VariabilityResult) -> String {
        switch MetricBands.steadiness(coefficientOfVariation: v.coefficientOfVariation) {
        case .verySteady: return String(localized: "sehr gleichmässig")
        case .steady: return String(localized: "gleichmässig")
        case .variable: return String(localized: "wechselnd")
        }
    }

    private func pacing(_ p: PacingResult) -> String {
        let secStr = MetricsFormat.decimal(abs(p.deltaSeconds))
        switch MetricBands.pacing(deltaPercent: p.deltaPercent) {
        case .negative: return String(localized: "2. Hälfte schneller (\(secStr) s /500 m)")
        case .even: return String(localized: "gleichmässig")
        case .positive: return String(localized: "2. Hälfte langsamer (\(secStr) s /500 m)")
        }
    }
}

// MARK: - Intervalle

private struct IntervalMetricsContent: View {
    let record: WorkoutRecord
    let model: RideMetricsModel
    let layout: MetricsLayout
    @Binding var info: MetricInfo?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MetricsLeadCard(text: RideHeadlineText.main(model.headline),
                            detail: model.detail.map { RideHeadlineText.detail($0) })
            if model.heartRateUnreliable {
                MetricsNote(text: MetricsText.unreliableNote)
            }
            MetricsColumns(columns: layout.columns(3)) {
                LoadTile(model: model, activeSeconds: model.metrics.activeSeconds) { info = .load }
                FadeTile(model: model) { info = .fade }
                RecoveryTile(model: model) { info = .recovery }
            }
            MetricsColumns(columns: layout.columns(2)) {
                RepsCard(model: model)
                SameWorkoutCard(model: model)
            }
            IntervalMoreCard(model: model) { info = .intensity }
        }
    }
}

private struct FadeTile: View {
    let model: RideMetricsModel
    var onInfo: () -> Void

    var body: some View {
        let title = String(localized: "Leistungsabfall")
        let done = model.metrics.intervals.value?.reps.filter(\.completed) ?? []
        if let f = model.metrics.intervals.value?.fadePercent, let first = done.first, let last = done.last {
            let firstStr = MetricsFormat.integer(first.power)
            let lastStr = MetricsFormat.integer(last.power)
            let posStr = "\(done.count)"
            MetricsTile(title: title, value: MetricsFormat.decimal(f), unit: "%",
                        note: String(localized: "Von \(firstStr) W (1.) auf \(lastStr) W (\(posStr).). Unter 5 % gilt als gut eingeteilt."),
                        chip: chip(f), onInfo: onInfo)
        } else {
            MetricsTile(title: title, value: "–",
                        note: String(localized: "Noch unsicher: braucht mindestens 2 fertige Wiederholungen."),
                        onInfo: onInfo)
        }
    }

    private func chip(_ f: Double) -> MetricsChip {
        switch MetricBands.fade(f) {
        case .good: return MetricsChip(String(localized: "gut eingeteilt"), kind: .ok)
        case .moderate: return MetricsChip(String(localized: "etwas nachgelassen"), kind: .info)
        case .notice: return MetricsChip(String(localized: "stark nachgelassen"), kind: .warn)
        }
    }
}

private struct RecoveryTile: View {
    let model: RideMetricsModel
    var onInfo: () -> Void

    var body: some View {
        let title = String(localized: "Erholungspuls")
        if let r = model.metrics.recovery.value {
            let drop = r.meanPassiveDrop ?? r.meanDrop
            MetricsTile(title: title, value: MetricsFormat.signed(-drop), unit: "/min",
                        note: note(r), chip: chip(drop), onInfo: onInfo)
        } else {
            MetricsTile(title: title, value: "–",
                        note: MetricsText.notComputed(title, model.metrics.recovery.reason ?? .noRecoveryPause),
                        onInfo: onInfo)
        }
    }

    private func note(_ r: HeartRateRecovery) -> String {
        let passive = r.events.filter { !$0.activeRest }
        let counted = passive.isEmpty ? r.events.count : passive.count
        var parts: [String] = []
        if counted == 1 {
            parts.append(String(localized: "Abfall in den 60 s nach der harten Belastung."))
        } else {
            let pauseStr = "\(counted)"
            parts.append(String(localized: "Mittel aus \(pauseStr) Pausen, je 60 s nach der Belastung."))
        }
        if let mean = model.recoveryMean {
            let meanStr = MetricsFormat.signed(-mean)
            parts.append(String(localized: "Dein Schnitt: \(meanStr)."))
        }
        if passive.isEmpty {
            parts.append(String(localized: "In der Pause weitergerudert – der Abfall ist dann kleiner."))
        }
        parts.append(String(localized: "Nur mit dir selbst vergleichen."))
        return parts.joined(separator: " ")
    }

    private func chip(_ drop: Double) -> MetricsChip {
        guard let mean = model.recoveryMean else {
            return MetricsChip(String(localized: "noch kein Vergleich"), kind: .na)
        }
        switch MetricBands.recoveryChange(drop: drop, mean: mean) {
        case .better: return MetricsChip(String(localized: "schneller als üblich"), kind: .ok)
        case .usual: return MetricsChip(String(localized: "wie üblich"), kind: .info)
        case .worse: return MetricsChip(String(localized: "langsamer als üblich"), kind: .info)
        }
    }
}

/// Tabelle je Wiederholung mit Ampel gegenüber dem Ziel der Phase (Symbol, nicht nur Farbe)
private struct RepsCard: View {
    let model: RideMetricsModel

    private var reps: [IntervalRep] { model.metrics.intervals.value?.reps ?? [] }
    private var showHR: Bool { !model.hidesHeartRate && reps.contains { $0.peakHeartRate != nil } }
    private var hasTargets: Bool { reps.contains { (model.lights[$0.index]?.overallLight ?? .none) != .none } }

    var body: some View {
        MetricsCard(String(localized: "Je Wiederholung"), footnote: footnote) {
            Grid(alignment: .trailing, horizontalSpacing: 14, verticalSpacing: 10) {
                GridRow {
                    Text(verbatim: "#").gridColumnAlignment(.leading)
                    Text("Watt")
                    Text("/500 m")
                    Text("Schlagzahl")
                    if showHR { Text("Puls max") }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.text2)
                ForEach(Array(reps.enumerated()), id: \.element.id) { i, rep in
                    RepRow(number: i + 1, rep: rep, result: model.lights[rep.index], showHR: showHR)
                }
            }
        }
    }

    private var footnote: String {
        hasTargets
            ? String(localized: "Häkchen = im Ziel, Pfeil = knapp daneben in diese Richtung (Ziel aus dem Programm).")
            : String(localized: "Dieses Programm hat kein Ziel je Wiederholung.")
    }
}

private struct RepRow: View {
    let number: Int
    let rep: IntervalRep
    let result: IntervalResult?
    let showHR: Bool

    var body: some View {
        GridRow {
            HStack(spacing: 6) {
                if let r = result, r.overallLight != .none {
                    LightSymbol(light: r.overallLight,
                                shouldIncrease: LightSymbol.paceDirection(r.averagePace ?? 0, target: r.targetPace),
                                size: 16)
                }
                Text(verbatim: "\(number)")
            }
            .gridColumnAlignment(.leading)
            Text(verbatim: MetricsFormat.integer(rep.power))
            Text(verbatim: rep.pace.map { Format.pace($0) } ?? "–")
            Text(verbatim: rep.strokeRate.map { MetricsFormat.integer($0) } ?? "–")
            if showHR { Text(verbatim: rep.peakHeartRate.map { "\($0)" } ?? "–") }
        }
        .font(.body.monospacedDigit())
        .foregroundStyle(rep.completed ? Theme.text : Theme.text2)
    }
}

/// Dieselbe Einheit, die letzten 3 Male: Schnitt der Wiederholungen in Watt, Achse ab 0, heute gelb
private struct SameWorkoutCard: View {
    let model: RideMetricsModel
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 190

    private struct Bar: Identifiable {
        let id: Int
        let label: String
        let watts: Double
        let today: Bool
    }

    private var bars: [Bar] {
        var out = model.intervalHistory.enumerated().map { i, e in
            Bar(id: i, label: MetricsFormat.shortDate(e.date), watts: e.meanPower, today: false)
        }
        if let iv = model.metrics.intervals.value {
            out.append(Bar(id: out.count, label: String(localized: "diese Fahrt"), watts: iv.meanPower, today: true))
        }
        return out
    }

    var body: some View {
        MetricsCard(String(localized: "Dieselbe Einheit, die letzten 3 Male"),
                    footnote: String(localized: "Schnitt der Wiederholungen in Watt.")) {
            if model.intervalHistory.isEmpty {
                MetricsNote(text: String(localized: "Noch kein Vergleich: Diese Einheit ruderst du zum ersten Mal."))
            } else {
                chart.frame(height: chartHeight)
            }
        }
    }

    private var chart: some View {
        let list = bars
        let top = (list.map(\.watts).max() ?? 100) * 1.2
        return Chart(list) { b in
            BarMark(x: .value("Fahrt", Double(b.id)), y: .value("Watt", b.watts), width: .fixed(36))
                .foregroundStyle(b.today ? Theme.accent : Theme.compareLine)
                .cornerRadius(5)
                .annotation(position: .top) {
                    Text(verbatim: MetricsFormat.integer(b.watts)).font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.text)
                }
        }
        .chartYScale(domain: 0...top)
        .chartXScale(domain: -0.5...(Double(list.count) - 0.5))
        .chartXAxis {
            AxisMarks(values: list.map { Double($0.id) }) { v in
                AxisValueLabel {
                    if let x = v.as(Double.self), list.indices.contains(Int(x)) {
                        let i = Int(x)
                        Text(verbatim: list[i].label).foregroundStyle(list[i].today ? Theme.text : Theme.text2)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel {
                    if let w = v.as(Double.self) { Text(verbatim: "\(MetricsFormat.integer(w)) W") }
                }
            }
        }
        .accessibilityChartDescriptor(SimpleChartDescriptor(
            title: String(localized: "Dieselbe Einheit, die letzten 3 Male"),
            summary: String(localized: "Schnitt der Wiederholungen in Watt."),
            xTitle: String(localized: "Fahrt"), yTitle: String(localized: "Watt"),
            series: [.init(name: String(localized: "Watt"), values: list.map { (label: $0.label, value: $0.watts) })]))
    }
}

private struct IntervalMoreCard: View {
    let model: RideMetricsModel
    var onInfo: () -> Void

    var body: some View {
        let m = model.metrics
        MetricsCard(String(localized: "Mehr Kennzahlen"), onInfo: onInfo) {
            VStack(alignment: .leading, spacing: 0) {
                if let a = m.intensityAreas.value, let s = a.shares {
                    let easyStr = MetricsFormat.percentNumber(s.easy)
                    let midStr = MetricsFormat.percentNumber(s.moderate)
                    let hardStr = MetricsFormat.percentNumber(s.hard)
                    MetricsRow(label: String(localized: "Intensität"),
                               value: String(localized: "locker \(easyStr) % · mittel \(midStr) % · hart \(hardStr) %"))
                    MetricsDivider()
                }
                if let rate = meanStrokeRate, let pace = meanPace {
                    let spmStr = MetricsFormat.integer(rate)
                    let paceStr = Format.pace(pace)
                    MetricsRow(label: String(localized: "Schlagzahl und Tempo der Wiederholungen"),
                               value: String(localized: "\(spmStr)/min · \(paceStr) /500 m"))
                }
                if let r = m.intensityAreas.reason {
                    MetricsNote(text: MetricsText.notComputed(String(localized: "Intensität"), r)).padding(.top, DS.Space.s)
                }
            }
        }
    }

    private var reps: [IntervalRep] { (model.metrics.intervals.value?.reps ?? []).filter(\.completed) }

    private var meanStrokeRate: Double? {
        let v = reps.compactMap(\.strokeRate).filter { $0 > 0 }
        return v.isEmpty ? nil : v.reduce(0, +) / Double(v.count)
    }

    /// Tempo über die Distanz der Wiederholungen (Zeit / Strecke × 500)
    private var meanPace: Double? {
        let d = reps.reduce(0) { $0 + $1.distance }, t = reps.reduce(0) { $0 + $1.duration }
        return d > 0 ? t / d * 500 : nil
    }
}
