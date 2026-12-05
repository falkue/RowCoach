import SwiftUI
import Charts
import SwiftData
import RowCoachKit

// „Kennzahlen im Verlauf“ (design/metriken/v3/b-verlauf-*.png; docs/design/metriken-*-review.md): Zeitraum 4 Wochen,
// 3 Monate oder Jahr; Hauptaussage, Leistungskurve mit Vorjahr und 2000-m-Prognose (Spanne), Herkunft der Kurve,
// Frische mit Trainingsstand, Ermüdung und Anstieg (Hinweis nach dem Medizin-Review), Belastungspunkte je Woche nach
// locker/mittel/hart, Leistung je Herzschlag in der Grundlage, Bestzeiten und Puls-Drift. Keine Benchmarks gegen
// Altersgruppen oder Bevölkerung und keine Einheiten aus Apple Health (Falk, 29.11.2026). Rechnet nur mit den
// zwischengespeicherten Digests (`MetricsDigestStore`), nie mit den Rohdaten aller Fahrten.

struct MetricsTrendView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(MetricsSettings.heartRateOffKey) private var heartRateOff = false
    @State private var range: MetricsRange = .threeMonths
    @State private var result: MetricsTrendResult?
    @State private var info: MetricInfo?
    @State private var refreshed = false
    private let store = MetricsDigestStore.shared

    init() {}

    private struct TaskKey: Equatable {
        var range: MetricsRange
        var heartRateOff: Bool
        var revision: Int
        var threshold: Int
    }

    private var layout: MetricsLayout { MetricsLayout(sizeClass: sizeClass, typeSize: typeSize) }
    private var threshold: Double? { ThresholdStore.shared.profile.thresholdW }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                MetricsHeader(kicker: String(localized: "Verlauf"), title: String(localized: "Deine Entwicklung"))
                rangePicker
                content
                MetricsSafetyFooter()
            }
            .padding(DS.Space.margin(compact: !layout.wide))
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .dsPageBackground()
        .environment(\.colorScheme, .dark)
        .navigationTitle(Text("Kennzahlen im Verlauf"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.bg, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { info = .safety } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel(Text("Hinweise zu den Kennzahlen"))
            }
        }
        .sheet(item: $info) { MetricInfoSheet(info: $0) }
        .task(id: TaskKey(range: range, heartRateOff: heartRateOff, revision: store.revision,
                          threshold: ThresholdStore.shared.revision)) { await compute() }
    }

    private var rangePicker: some View {
        Picker(String(localized: "Zeitraum"), selection: $range) {
            Text("4 Wochen").tag(MetricsRange.month)
            Text("3 Monate").tag(MetricsRange.threeMonths)
            Text("Jahr").tag(MetricsRange.year)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 420, alignment: .leading)
    }

    @ViewBuilder private var content: some View {
        if let r = result {
            if r.rides == 0 && store.digests.isEmpty {
                DSEmptyState(title: String(localized: "Noch keine Fahrten"), systemImage: "chart.xyaxis.line",
                             text: String(localized: "Nach den ersten Fahrten erscheinen hier Leistungskurve, Frische und Belastung je Woche."))
            } else {
                TrendContent(result: r, range: range, threshold: threshold, heartRateOff: heartRateOff,
                             layout: layout, info: $info)
            }
        } else {
            ProgressView().frame(maxWidth: .infinity, minHeight: 200)
        }
    }

    private func compute() async {
        if store.revision == 0 && !refreshed {
            refreshed = true
            await store.refresh(container: context.container)
            return   // revision ändert sich → task(id:) rechnet mit den Digests neu
        }
        let digests = store.all
        let t = threshold
        let b = ThresholdStore.shared.profile.exponentB
        let off = heartRateOff
        let r = range
        result = await Task.detached(priority: .userInitiated) {
            let list = off ? digests.map { $0.withoutHeartRate() } : digests
            // keine Einheiten aus Apple Health (externalLoads leer): zählt nur Fahrten auf dem Rudergerät
            return MetricsTrend.compute(digests: list, range: r, now: Date(), exponent: b) { _ in t }
        }.value
        if !refreshed {
            refreshed = true
            await store.refresh(container: context.container)   // neue Fahrten seit dem letzten Lesen
        }
    }
}

// MARK: - Inhalt

private struct TrendContent: View {
    let result: MetricsTrendResult
    let range: MetricsRange
    let threshold: Double?
    let heartRateOff: Bool
    let layout: MetricsLayout
    @Binding var info: MetricInfo?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MetricsLeadCard(text: TrendText.main(result.headline), detail: TrendText.detail(result))
            MetricsColumns(columns: layout.columns(2), weights: [1.25, 1]) {
                PowerCurveCard(result: result, range: range, threshold: threshold) { info = .powerCurve }
                FreshnessCard(result: result) { info = .freshness }
            }
            MetricsColumns(columns: layout.columns(2)) {
                WeeklyLoadCard(result: result, wide: layout.wide) { info = .weeklyLoad }
                EfficiencyTrendCard(result: result, range: range, heartRateOff: heartRateOff) { info = .efficiencyTrend }
            }
            ComparisonCard(result: result, heartRateOff: heartRateOff)
        }
    }
}

enum TrendText {
    static func main(_ h: TrendHeadline) -> String {
        switch h {
        case .stronger(let c):
            let diffStr = MetricsFormat.integer(c)
            return String(localized: "Du wirst stärker: deine beste Leistung liegt \(diffStr) % über dem Vorjahr.")
        case .weaker(let c):
            let diffStr = MetricsFormat.integer(c)
            return String(localized: "Deine beste Leistung liegt \(diffStr) % unter dem Vorjahr.")
        case .sameAsLastYear:
            return String(localized: "Deine beste Leistung liegt auf dem Niveau des Vorjahrs.")
        case .moreEfficient(let e):
            let diffStr = MetricsFormat.integer(e)
            return String(localized: "Deine Grundlage wird effizienter: Leistung je Herzschlag \(diffStr) % höher.")
        case .lessEfficient(let e):
            let diffStr = MetricsFormat.integer(e)
            return String(localized: "Leistung je Herzschlag in der Grundlage \(diffStr) % tiefer – Hitze, Schlaf oder ein Infekt können mitspielen.")
        case .rides(let n):
            let numStr = "\(n)"
            return String(localized: "Fahrten im Zeitraum: \(numStr).")
        case .noRides:
            return String(localized: "Keine Fahrten in diesem Zeitraum.")
        }
    }

    /// Prognose und Frische als zweiter Satz
    static func detail(_ r: MetricsTrendResult) -> String? {
        var parts: [String] = []
        if let p = r.bests.prognosis2k.value { parts.append(prognosis(p)) }
        if let band = r.formBand { parts.append(testAdvice(band)) }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    static func prognosis(_ p: Prognosis2k) -> String {
        let timeStr = Format.duration(p.time)
        let fastStr = Format.duration(p.displayFastest)
        let slowStr = Format.duration(p.displaySlowest)
        return String(localized: "Prognose 2000 m: \(timeStr) (Spanne \(fastStr)–\(slowStr)).")
    }

    static func testAdvice(_ band: MetricBands.FormBand) -> String {
        switch band {
        case .tired: return String(localized: "Du bist gerade müde – vor einem Test 2–3 lockere Tage einplanen.")
        case .neutral: return String(localized: "Für einen Test erst nach 2–3 lockeren Tagen frisch genug.")
        case .fresh: return String(localized: "Frisch genug für einen Test.")
        }
    }

    static func rangeName(_ r: MetricsRange) -> String {
        switch r {
        case .week: return String(localized: "in 7 Tagen")
        case .month: return String(localized: "in 4 Wochen")
        case .threeMonths: return String(localized: "in 3 Monaten")
        case .year: return String(localized: "in einem Jahr")
        }
    }

    static func formName(_ band: MetricBands.FormBand) -> String {
        switch band {
        case .tired: return String(localized: "Müde")
        case .neutral: return String(localized: "Im Training")
        case .fresh: return String(localized: "Frisch")
        }
    }
}

// MARK: - Leistungskurve

private struct PowerCurveCard: View {
    let result: MetricsTrendResult
    let range: MetricsRange
    let threshold: Double?
    var onInfo: () -> Void

    var body: some View {
        MetricsCard(String(localized: "Leistungskurve"), footnote: footnote, onInfo: onInfo) {
            if result.bests.powerCurve.count >= 2 {
                legend
                PowerCurveChart(current: result.bests.powerCurve, previous: result.previousYearPowerCurve,
                                prognosis: result.bests.prognosis2k.value, threshold: threshold)
            } else {
                MetricsNote(text: String(localized: "Noch unsicher: zu wenige Fahrten für eine Leistungskurve."))
            }
        }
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
        LegendSwatch(color: Theme.powerLine, text: String(localized: "beste Leistung im Zeitraum"))
        if !result.previousYearPowerCurve.isEmpty {
            LegendSwatch(color: Theme.compareLine, text: String(localized: "Vorjahr"), dashed: true)
        }
    }

    /// Herkunft der Kurve: Zahl der Fahrten, letzter Test, Grundlage der Prognose (Sport-Review Runde 2 Nr. 4)
    private var footnote: String {
        let rideCountStr = "\(result.rides)"
        var parts = [String(localized: "Beste Durchschnittsleistung je Dauer aus \(rideCountStr) Fahrten.")]
        if let test = lastTest {
            let dateStr = MetricsFormat.shortDate(test.date)
            let kindStr = test.source?.title ?? String(localized: "Test")
            parts.append(String(localized: "Letzter Test: \(kindStr) am \(dateStr)."))
        } else {
            parts.append(String(localized: "Noch kein Test: die Kurve stammt aus normalen Fahrten und liegt deshalb eher zu tief."))
        }
        if let p = result.bests.prognosis2k.value {
            let basisStr = MetricsFormat.curveDuration(p.basisDuration)
            parts.append(String(localized: "Die Prognose rechnet aus deinem besten Wert über \(basisStr) hoch; Testtagesform und Modell streuen zusammen etwa ± 5 %."))
            if !(360...900).contains(p.basisDuration) {
                parts.append(String(localized: "Kein Bestwert nahe 7–10 Minuten – die Prognose ist deshalb unsicherer."))
            }
        }
        return parts.joined(separator: " ")
    }

    private var lastTest: ThresholdEstimate? {
        ThresholdStore.shared.profile.estimates.filter { $0.source?.isTest == true }.max { $0.date < $1.date }
    }
}

private struct PowerCurveChart: View {
    let current: [PowerCurvePoint]
    let previous: [PowerCurvePoint]
    let prognosis: Prognosis2k?
    let threshold: Double?
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 230

    private static let ticks: [Double] = [10, 30, 60, 120, 240, 600, 1200, 3600]

    private var yMax: Double {
        let all = current.map(\.power) + previous.map(\.power) + [threshold ?? 0]
        return ((all.max() ?? 200) * 1.1 / 50).rounded(.up) * 50
    }

    private var yMin: Double {
        let all = current.map(\.power) + previous.map(\.power) + (threshold.map { [$0] } ?? [])
        return max(((all.min() ?? 0) * 0.85 / 50).rounded(.down) * 50, 0)
    }

    var body: some View {
        Chart {
            ForEach(previous) { p in
                LineMark(x: .value("Dauer", p.duration), y: .value("Leistung", p.power),
                         series: .value("Kurve", "previous"))
                    .foregroundStyle(Theme.compareLine)
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [2, 4]))
            }
            ForEach(current) { p in
                LineMark(x: .value("Dauer", p.duration), y: .value("Leistung", p.power),
                         series: .value("Kurve", "current"))
                    .foregroundStyle(Theme.powerLine)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                PointMark(x: .value("Dauer", p.duration), y: .value("Leistung", p.power))
                    .foregroundStyle(Theme.powerLine)
                    .symbolSize(30)
            }
            if let t = threshold, t > 0 {
                RuleMark(y: .value("Schwelle", t))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                    .foregroundStyle(Theme.text2)
                    .annotation(position: .bottom, alignment: .leading) {
                        Text(verbatim: thresholdLabel(t)).font(.caption).foregroundStyle(Theme.text2)
                    }
            }
            if let p = prognosis, p.time >= 10, p.time <= 3600 {
                RuleMark(x: .value("2000 m", p.time))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .foregroundStyle(Theme.text3)
                    .annotation(position: .top, alignment: .trailing) {
                        Text("2000 m").font(.caption).foregroundStyle(Theme.text2)
                    }
            }
        }
        .chartXScale(domain: 10.0...3600.0, type: .log)
        .chartYScale(domain: yMin...yMax)
        .chartXAxis {
            AxisMarks(values: Self.ticks) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel {
                    if let d = v.as(Double.self) { Text(verbatim: MetricsFormat.curveDuration(d)) }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel {
                    if let w = v.as(Double.self) { Text(verbatim: "\(MetricsFormat.integer(w)) W") }
                }
            }
        }
        .frame(height: chartHeight)
        .accessibilityChartDescriptor(descriptor)
    }

    private func thresholdLabel(_ t: Double) -> String {
        let wattStr = MetricsFormat.integer(t)
        return String(localized: "Schwelle \(wattStr) W")
    }

    private var descriptor: SimpleChartDescriptor {
        var series = [SimpleChartDescriptor.Series(
            name: String(localized: "beste Leistung im Zeitraum"),
            values: current.map { (label: MetricsFormat.curveDuration($0.duration), value: $0.power) })]
        if !previous.isEmpty {
            series.append(.init(name: String(localized: "Vorjahr"),
                                values: previous.map { (label: MetricsFormat.curveDuration($0.duration), value: $0.power) }))
        }
        return SimpleChartDescriptor(title: String(localized: "Leistungskurve"),
                                     summary: String(localized: "Beste Durchschnittsleistung je Dauer in Watt."),
                                     xTitle: String(localized: "Dauer"), yTitle: String(localized: "Watt"), series: series)
    }
}

// MARK: - Frische

private struct FreshnessCard: View {
    let result: MetricsTrendResult
    var onInfo: () -> Void

    var body: some View {
        MetricsCard(String(localized: "Frische"), footnote: footnote, onInfo: onInfo) {
            if let today = result.today {
                FreshnessScale(form: today.form)
                stateLine(today)
                VStack(alignment: .leading, spacing: 0) {
                    MetricsRow(label: String(localized: "Trainingsstand (6 Wochen)"),
                               value: MetricsFormat.integer(today.fitness))
                    MetricsDivider()
                    MetricsRow(label: String(localized: "Ermüdung (7 Tage)"), value: MetricsFormat.integer(today.fatigue))
                    MetricsDivider()
                    MetricsRow(label: String(localized: "Anstieg Trainingsstand"), value: rampText(today))
                }
                if result.rampHint != nil {
                    Label {
                        Text("Dein Trainingsstand steigt seit zwei Wochen schneller als üblich. Das ist oft gewollt; plane bald eine leichtere Woche ein, damit dein Körper nachkommt.")
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "exclamationmark.circle").foregroundStyle(Theme.warn)
                    }
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                }
                if !result.fitnessReliable {
                    MetricsNote(text: String(localized: "Noch unsicher: Trainingsstand – weniger als 6 Wochen Daten."))
                }
                if result.missingThreshold {
                    MetricsNote(text: MetricsText.notComputed(String(localized: "Belastungspunkte"), .noThreshold))
                }
            }
        }
    }

    private func stateLine(_ today: FitnessPoint) -> some View {
        let band = MetricBands.form(today.form)
        let formStr = MetricsFormat.signed(today.form)
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(TrendText.formName(band)).font(.title2.weight(.bold))
            Text(String(localized: "· Frische \(formStr)")).font(.body).monospacedDigit().foregroundStyle(Theme.text2)
        }
        .accessibilityElement(children: .combine)
    }

    private func rampText(_ today: FitnessPoint) -> String {
        guard let r = result.rampLastWeek else { return "–" }
        let limit = result.rampHint?.limit ?? (today.fitness < MetricsTrend.rampLowFitness
            ? MetricsTrend.rampHintLimitLowFitness : MetricsTrend.rampHintLimit)
        let rampStr = MetricsFormat.signed(r, digits: 1)
        let label: String
        if r < 0 {
            label = String(localized: "Trainingsstand sinkt")
        } else if r <= limit {
            label = String(localized: "ruhiger Aufbau")
        } else {
            label = String(localized: "zügiger Aufbau")
        }
        return String(localized: "\(rampStr) pro Woche · \(label)")
    }

    private var footnote: String {
        var parts: [String] = []
        if let band = result.formBand {
            switch band {
            case .fresh: parts.append(String(localized: "Frisch genug für einen Test. Vor dem Test fragt die App kurz nach deiner Gesundheit."))
            case .neutral, .tired: parts.append(String(localized: "Vor einem Test frisch sein: mit 2–3 lockeren Tagen erreichst du den grünen Bereich."))
            }
        }
        parts.append(String(localized: "Zählt nur Fahrten auf dem Rudergerät."))
        return parts.joined(separator: " ")
    }
}

/// Skala müde · im Training · frisch (−30 … +25) mit gelber Markierung für heute
private struct FreshnessScale: View {
    let form: Double
    private static let lo = -30.0, hi = 25.0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let tiredW = w * 20 / 55, midW = w * 20 / 55
            let pos = (min(max(form, Self.lo), Self.hi) - Self.lo) / (Self.hi - Self.lo) * w
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    segment(String(localized: "müde"), Color(red: 0.788, green: 0.827, blue: 0.890), Theme.onAccent)
                        .frame(width: tiredW)
                    segment(String(localized: "im Training"), Color(red: 0.561, green: 0.635, blue: 0.769), .white)
                        .frame(width: midW)
                    segment(String(localized: "frisch"), Theme.ok, Theme.onAccent)
                }
                .frame(height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                // Markierung unter der Leiste (überdeckt die Beschriftung nicht)
                Image(systemName: "triangle.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 14, height: 12)
                    .offset(x: min(max(pos - 7, 0), w - 14), y: 32)
            }
        }
        .frame(height: 46)
        .accessibilityElement()
        .accessibilityLabel(Text("Frische"))
        .accessibilityValue(Text(TrendText.formName(MetricBands.form(form))))
    }

    private func segment(_ text: String, _ color: Color, _ ink: Color) -> some View {
        Text(text).font(.footnote.weight(.semibold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.vertical, 4)
            .background(color)
    }
}

// MARK: - Belastungspunkte je Woche

private struct WeeklyLoadCard: View {
    let result: MetricsTrendResult
    let wide: Bool
    var onInfo: () -> Void
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 190

    private struct Segment: Identifiable {
        let id: String
        let week: Date
        let area: String
        let points: Double
        let isLast: Bool
    }

    private static let levels: [IntensityLevel] = [.easy, .moderate, .hard]

    private var areaNames: [String] {
        [String(localized: "locker"), String(localized: "mittel"), String(localized: "hart")]
    }

    private var segments: [Segment] {
        let names = areaNames
        let lastStart = result.weeks.last?.start
        return result.weeks.flatMap { w -> [Segment] in
            let values = [w.areaPoints.easy, w.areaPoints.moderate, w.areaPoints.hard]
            return (0..<3).map { i in
                Segment(id: "\(w.start.timeIntervalSince1970)-\(i)", week: w.start, area: names[i], points: values[i],
                        isLast: w.start == lastStart && i == 2)
            }
        }
    }

    var body: some View {
        MetricsCard(String(localized: "Belastungspunkte je Woche"), footnote: footnote, onInfo: onInfo) {
            legend
            chart.frame(height: chartHeight)
        }
    }

    private var legend: some View {
        HStack(spacing: DS.Space.m) {
            ForEach(0..<3, id: \.self) { i in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2).fill(Theme.levelColor(Self.levels[i])).frame(width: 10, height: 10)
                    Text(areaNames[i])
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(Theme.text2)
        .accessibilityHidden(true)
    }

    private var chart: some View {
        let names = areaNames
        let list = segments
        let step = max(1, Int((Double(result.weeks.count) / (wide ? 5 : 3)).rounded(.up)))
        let cal = TrainingCalendar.swiss()
        return Chart(list) { s in
            BarMark(x: .value("Woche", s.week, unit: .weekOfYear), y: .value("Punkte", s.points))
                .foregroundStyle(by: .value("Bereich", s.area))
                .annotation(position: .top) {
                    if s.isLast {
                        Text("jetzt").font(.caption.weight(.bold)).foregroundStyle(Theme.accent)
                    }
                }
        }
        .chartForegroundStyleScale(domain: names, range: [Theme.levelColor(.easy), Theme.levelColor(.moderate),
                                                         Theme.levelColor(.hard)])
        .chartLegend(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear, count: step)) { v in
                AxisValueLabel {
                    if let d = v.as(Date.self) {
                        let week = cal.component(.weekOfYear, from: d)
                        Text(String(localized: "KW \(week)"))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel()
            }
        }
        .accessibilityChartDescriptor(SimpleChartDescriptor(
            title: String(localized: "Belastungspunkte je Woche"),
            summary: footnote,
            xTitle: String(localized: "Woche"), yTitle: String(localized: "Belastungspunkte"),
            series: [.init(name: String(localized: "Belastungspunkte"),
                           values: result.weeks.map { w in
                               let week = cal.component(.weekOfYear, from: w.start)
                               return (label: String(localized: "KW \(week)"), value: w.loadPoints)
                           })]))
    }

    private var footnote: String {
        var parts: [String] = []
        if let last = result.weeks.last {
            let pointsStr = MetricsFormat.integer(last.loadPoints)
            parts.append(String(localized: "Diese Woche \(pointsStr) Punkte."))
        }
        if let s = result.intensityAreas.shares {
            let easyStr = MetricsFormat.percentNumber(s.easy)
            let restStr = MetricsFormat.percentNumber(s.moderate + s.hard)
            parts.append(String(localized: "Nach Zeit warst du im Zeitraum \(easyStr) % locker und \(restStr) % mittel oder hart."))
        }
        return parts.joined(separator: " ")
    }
}

// MARK: - Leistung je Herzschlag in der Grundlage

private struct EfficiencyTrendCard: View {
    let result: MetricsTrendResult
    let range: MetricsRange
    let heartRateOff: Bool
    var onInfo: () -> Void
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 160

    private var points: [EfficiencyPoint] { result.efficiency }

    var body: some View {
        let title = String(localized: "Leistung je Herzschlag in der Grundlage")
        MetricsCard(title, footnote: heartRateOff ? nil : String(localized: "Nur lockere Fahrten ab 20 min mit Brustgurt. Hitze, schlechter Schlaf oder Krankheit drücken den Wert – einzelne Ausreisser nicht überbewerten."),
                    onInfo: onInfo) {
            if heartRateOff {
                MetricsNote(text: MetricsText.notComputed(String(localized: "Leistung je Herzschlag"), .heartRateDisabled))
            } else if points.isEmpty {
                MetricsNote(text: String(localized: "Noch keine passende Fahrt: gezählt werden gleichmässige, lockere Fahrten ab 20 Minuten mit Brustgurt."))
            } else {
                headline
                chart.frame(height: chartHeight)
            }
        }
    }

    @ViewBuilder private var headline: some View {
        let lastStr = MetricsFormat.integer(points.last?.workPerHeartbeat ?? 0)
        if let c = result.efficiencyChangePercent {
            let changeStr = MetricsFormat.signed(c)
            let rangeStr = TrendText.rangeName(range)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: "\(changeStr) %").font(.title2.weight(.bold)).monospacedDigit()
                Text(String(localized: "\(rangeStr) · \(lastStr) Joule je Schlag")).font(.body).foregroundStyle(Theme.text2)
            }
            .accessibilityElement(children: .combine)
        } else {
            let haveStr = "\(points.count)"
            let needStr = "\(MetricsTrend.minEfficiencyTrendRides)"
            MetricsNote(text: String(localized: "Noch unsicher: \(haveStr) von \(needStr) Fahrten für einen Trend. Zuletzt \(lastStr) Joule je Schlag."))
        }
    }

    /// Regressionsgerade (nur ab der Mindestzahl Fahrten)
    private var fit: (start: EfficiencyPoint, end: EfficiencyPoint, a: Double, b: Double)? {
        guard points.count >= MetricsTrend.minEfficiencyTrendRides, let first = points.first, let last = points.last
        else { return nil }
        let xs = points.map { $0.date.timeIntervalSince(first.date) / 86_400 }
        let ys = points.map(\.workPerHeartbeat)
        let n = Double(points.count)
        let mx = xs.reduce(0, +) / n, my = ys.reduce(0, +) / n
        let sxx = xs.reduce(0) { $0 + ($1 - mx) * ($1 - mx) }
        guard sxx > 0 else { return nil }
        let slope = zip(xs, ys).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) } / sxx
        let a = my - slope * mx
        return (first, last, a, a + slope * (xs.last ?? 0))
    }

    private var chart: some View {
        let ys = points.map(\.workPerHeartbeat)
        let lo = ((ys.min() ?? 30) - 2).rounded(.down), hi = ((ys.max() ?? 50) + 2).rounded(.up)
        let line = fit
        return Chart {
            ForEach(points) { p in
                PointMark(x: .value("Datum", p.date), y: .value("Joule", p.workPerHeartbeat))
                    .foregroundStyle(Theme.powerLine.opacity(0.55))
                    .symbolSize(40)
            }
            if let line {
                LineMark(x: .value("Datum", line.start.date), y: .value("Trend", line.a), series: .value("Reihe", "fit"))
                    .foregroundStyle(Theme.powerLine)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                LineMark(x: .value("Datum", line.end.date), y: .value("Trend", line.b), series: .value("Reihe", "fit"))
                    .foregroundStyle(Theme.powerLine)
                    .lineStyle(StrokeStyle(lineWidth: 3))
            }
        }
        .chartYScale(domain: lo...hi)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { v in
                AxisValueLabel {
                    if let d = v.as(Date.self) { Text(verbatim: MetricsFormat.shortDate(d)) }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { v in
                AxisGridLine().foregroundStyle(Theme.cardStroke)
                AxisValueLabel {
                    if let j = v.as(Double.self) { Text(verbatim: "\(MetricsFormat.integer(j)) J") }
                }
            }
        }
        .accessibilityChartDescriptor(SimpleChartDescriptor(
            title: String(localized: "Leistung je Herzschlag in der Grundlage"),
            summary: String(localized: "Joule je Herzschlag je lockerer Fahrt."),
            xTitle: String(localized: "Datum"), yTitle: String(localized: "Joule"),
            series: [.init(name: String(localized: "Joule"),
                           values: points.map { (label: MetricsFormat.shortDate($0.date), value: $0.workPerHeartbeat) })]))
    }
}

// MARK: - Im Vergleich (nur mit dir selbst)

private struct ComparisonCard: View {
    let result: MetricsTrendResult
    let heartRateOff: Bool

    var body: some View {
        MetricsCard(String(localized: "Im Vergleich")) {
            VStack(alignment: .leading, spacing: 0) {
                NavigationLink {
                    RecordsView()
                } label: {
                    MetricsRow(label: String(localized: "Bestzeiten"), value: bestsText, showsChevron: true)
                }
                .buttonStyle(.plain)
                MetricsDivider()
                if heartRateOff {
                    MetricsNote(text: MetricsText.notComputed(String(localized: "Puls-Drift"), .heartRateDisabled))
                        .padding(.top, DS.Space.s)
                } else {
                    MetricsRow(label: String(localized: "Puls-Drift lange Fahrten"), value: driftText)
                }
            }
        }
    }

    private var bestsText: String {
        let targets = result.bests.efforts.keys.compactMap { EffortTarget(id: $0) }.sorted()
        guard let first = targets.first, let last = targets.last else { return String(localized: "keine im Zeitraum") }
        if first == last { return first.title }
        let fromStr = first.title
        let toStr = last.title
        return String(localized: "\(fromStr) bis \(toStr)")
    }

    private var driftText: String {
        guard let last = result.decoupling.last else { return String(localized: "noch keine auswertbare Fahrt") }
        let driftStr = MetricsFormat.decimal(last.value)
        guard let s = result.decouplingSlopePerWeek else { return String(localized: "zuletzt \(driftStr) %") }
        switch MetricBands.decouplingTrend(slopePerWeek: s) {
        case .better: return String(localized: "zuletzt \(driftStr) % · sinkt")
        case .usual: return String(localized: "zuletzt \(driftStr) % · gleich")
        case .worse: return String(localized: "zuletzt \(driftStr) % · steigt")
        }
    }
}
