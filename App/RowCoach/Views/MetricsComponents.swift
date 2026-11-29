import SwiftUI
import Charts
import Accessibility
import RowCoachKit

// Gemeinsame Bausteine der Ansichten „Kennzahlen“ (AdvancedMetricsView) und „Kennzahlen im Verlauf“
// (MetricsTrendView), nach design/metriken/v3 und docs/design/metriken-*-review.md: Kopf mit Kicker, Hauptaussage,
// Kacheln mit Wert, Erklärung und Einordnung (Chip mit Symbol, nie nur Farbe), Karten, Zeilen, Hinweise
// „Nicht berechnet“/„Noch unsicher“, Sicherheitshinweis mit Langfassung, Erklärtexte als Sheet.

// MARK: - Spalten

/// Ordnet Karten in Spalten gleicher Höhe an (iPad, `columns` > 1) oder untereinander (iPhone, grosse Schrift).
/// `weights` = relative Breiten der Spalten (z. B. [1.25, 1] wie im Mockup).
struct MetricsColumns: Layout {
    var columns: Int
    var weights: [CGFloat] = []
    var spacing: CGFloat = 12

    private func widths(_ total: CGFloat) -> [CGFloat] {
        let n = max(columns, 1)
        let w = (0..<n).map { i in i < weights.count ? weights[i] : 1 }
        let sum = w.reduce(0, +)
        let usable = max(total - spacing * CGFloat(n - 1), 0)
        return w.map { usable * $0 / sum }
    }

    /// Zeilen: Höhe je Zeile (grösste Karte der Zeile)
    private func rowHeights(_ subviews: Subviews, width: CGFloat) -> [CGFloat] {
        let n = max(columns, 1)
        let ws = widths(width)
        var out: [CGFloat] = []
        var i = 0
        while i < subviews.count {
            var h: CGFloat = 0
            for c in 0..<n where i + c < subviews.count {
                h = max(h, subviews[i + c].sizeThatFits(ProposedViewSize(width: ws[c], height: nil)).height)
            }
            out.append(h)
            i += n
        }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 700
        let rows = rowHeights(subviews, width: width)
        let height = rows.reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let n = max(columns, 1)
        let ws = widths(bounds.width)
        let rows = rowHeights(subviews, width: bounds.width)
        var y = bounds.minY
        for (r, h) in rows.enumerated() {
            var x = bounds.minX
            for c in 0..<n {
                let i = r * n + c
                guard i < subviews.count else { break }
                subviews[i].place(at: CGPoint(x: x, y: y), anchor: .topLeading,
                                  proposal: ProposedViewSize(width: ws[c], height: h))
                x += ws[c] + spacing
            }
            y += h + spacing
        }
    }
}

/// Spaltenzahl: iPad bzw. breites Fenster mehrspaltig, iPhone und grosse Schrift (ab AX1) einspaltig
struct MetricsLayout {
    let wide: Bool

    init(sizeClass: UserInterfaceSizeClass?, typeSize: DynamicTypeSize) {
        wide = sizeClass == .regular && !typeSize.isAccessibilitySize
    }

    func columns(_ n: Int) -> Int { wide ? n : 1 }
}

// MARK: - Kopf und Hauptaussage

struct MetricsHeader: View {
    let kicker: String
    let title: String
    var subtitle: String? = nil
    var isExample = false

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            HStack(spacing: DS.Space.s) {
                BahnMarker(height: 9)
                Text(kicker.uppercased()).font(.subheadline.weight(.bold)).tracking(1.5).foregroundStyle(Theme.accent)
                if isExample { DSChip(String(localized: "Beispiel")) }
            }
            Text(title).font(DSFont.pageTitle).fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Hauptaussage als Satz, darunter ein kleinerer Satz; gelbe Kante = „du/heute“
struct MetricsLeadCard: View {
    let text: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(text).font(.title3).foregroundStyle(Theme.text).fixedSize(horizontal: false, vertical: true)
            if let detail {
                Text(detail).font(.body).foregroundStyle(Theme.text2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, DS.Space.m)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: DS.Radius.tile, bottomLeadingRadius: DS.Radius.tile)
                .fill(Theme.accent).frame(width: 4)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Einordnung

/// Chip mit Symbol und Rand (Bedeutung nie nur über Farbe): ✓ gut, ! Hinweis, • neutral, – nicht berechnet
struct MetricsChip: View {
    enum Kind { case ok, warn, info, na }
    let text: String
    let kind: Kind

    init(_ text: String, kind: Kind) {
        self.text = text
        self.kind = kind
    }

    private var color: Color {
        switch kind {
        case .ok: return Theme.ok
        case .warn: return Theme.warn
        case .info: return Theme.text2
        case .na: return Theme.text3
        }
    }

    private var symbol: String {
        switch kind {
        case .ok: return "checkmark"
        case .warn: return "exclamationmark"
        case .info: return "circle.fill"
        case .na: return "minus"
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: symbol).font(.caption2.weight(.bold)).imageScale(kind == .info ? .small : .medium)
                .accessibilityHidden(true)
            Text(text).font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
        .overlay(Capsule().strokeBorder(color, lineWidth: 1))
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Karten

/// Karte mit Titel in Versalien; mit `onInfo` erscheint ein Chevron und die Karte öffnet die Erklärung
struct MetricsCard<Content: View>: View {
    let title: String
    var footnote: String? = nil
    var onInfo: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    init(_ title: String, footnote: String? = nil, onInfo: (() -> Void)? = nil,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.footnote = footnote
        self.onInfo = onInfo
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            MetricsCardTitle(title: title, onInfo: onInfo)
            content()
            if let footnote {
                Text(footnote).font(.subheadline).foregroundStyle(Theme.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DS.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous).strokeBorder(Theme.cardStroke))
    }
}

struct MetricsCardTitle: View {
    let title: String
    var onInfo: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).dsLabelStyle().fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: DS.Space.s)
            if let onInfo {
                Button(action: onInfo) {
                    Image(systemName: "chevron.right").font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.text3)
                        .frame(minWidth: 44, minHeight: 32, alignment: .trailing)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text("Erklärung: \(title)"))
            }
        }
    }
}

/// Kachel: Titel, grosser Wert mit Einheit, ein erklärender Satz, Einordnung als Chip
struct MetricsTile: View {
    let title: String
    let value: String
    var unit: String? = nil
    let note: String
    var chip: MetricsChip? = nil
    /// VoiceOver: ganzer Satz statt der Einzelteile
    var accessibilityText: String? = nil
    var onInfo: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            MetricsCardTitle(title: title, onInfo: onInfo)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value).font(.system(.largeTitle, design: .default).weight(.bold)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.6)
                if let unit { Text(unit).font(.headline).foregroundStyle(Theme.text2) }
            }
            Text(note).font(.body).foregroundStyle(Theme.text2).fixedSize(horizontal: false, vertical: true)
            if let chip { chip }
        }
        .padding(DS.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous).strokeBorder(Theme.cardStroke))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityText ?? "\(title): \(value) \(unit ?? ""). \(note)"))
        .accessibilityAction(named: Text("Erklärung")) { onInfo?() }
    }
}

/// Zeile: Bezeichnung links, Wert rechts (fett, feste Ziffernbreite); bei grosser Schrift untereinander
struct MetricsRow: View {
    let label: String
    let value: String
    var showsChevron = false

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) { labelText; valueText }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: DS.Space.m) {
                    labelText
                    Spacer(minLength: DS.Space.s)
                    valueText.multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var labelText: some View {
        Text(label).font(.body).foregroundStyle(Theme.text).fixedSize(horizontal: false, vertical: true)
    }

    private var valueText: some View {
        HStack(spacing: 6) {
            Text(value).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            if showsChevron {
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.text3)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct MetricsDivider: View {
    var body: some View { Rectangle().fill(Theme.cardStroke).frame(height: 1) }
}

/// „Nicht berechnet: …“ bzw. „Noch unsicher: …“ (kursiv, `text2`)
struct MetricsNote: View {
    let text: String

    var body: some View {
        Text(text).font(.subheadline).italic().foregroundStyle(Theme.text2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Drei Bereiche

/// Balken locker/mittel/hart mit Legende (Prozent nach Zeit)
struct IntensityAreasBar: View {
    let areas: IntensityAreas

    private struct Part: Identifiable {
        let id: Int
        let label: String
        let share: Double
        let color: Color
    }

    private var parts: [Part] {
        guard let s = areas.shares else { return [] }
        return [Part(id: 0, label: String(localized: "locker"), share: s.easy, color: Theme.levelColor(.easy)),
                Part(id: 1, label: String(localized: "mittel"), share: s.moderate, color: Theme.levelColor(.moderate)),
                Part(id: 2, label: String(localized: "hart"), share: s.hard, color: Theme.levelColor(.hard))]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(parts.filter { $0.share > 0 }) { p in
                        Rectangle().fill(p.color)
                            .frame(width: max(geo.size.width * p.share - 2, 2))
                    }
                }
            }
            .frame(height: 16)
            .clipShape(Capsule())
            .accessibilityHidden(true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DS.Space.m) { legend }
                VStack(alignment: .leading, spacing: 4) { legend }
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var legend: some View {
        ForEach(parts) { p in
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2).fill(p.color).frame(width: 10, height: 10).accessibilityHidden(true)
                Text(MetricsFormat.areaShare(p.label, p.share)).font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.text2)
            }
        }
    }
}

// MARK: - Sicherheitshinweis

/// Kurzer Hinweis unten auf jeder Kennzahlen-Seite, „Mehr dazu“ öffnet die Langfassung (gleich auf allen Seiten,
/// Medizin-Review Runde 2 Nr. 4)
struct MetricsSafetyFooter: View {
    @State private var showLong = false

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Label {
                Text(MetricsText.safetyShort).font(.subheadline).foregroundStyle(Theme.text2)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "info.circle").foregroundStyle(Theme.text2)
            }
            Button(String(localized: "Mehr dazu")) { showLong = true }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.link)
                .buttonStyle(.borderless)
                .padding(.leading, 28)
        }
        .padding(.top, DS.Space.s)
        .sheet(isPresented: $showLong) {
            MetricInfoSheet(info: .safety)
        }
    }
}

// MARK: - Erklärungen

/// Erklärtexte hinter den Chevrons (Sheet)
enum MetricInfo: String, Identifiable {
    case load, workPerHeartbeat, decoupling, intensity, fade, recovery, powerCurve, freshness, weeklyLoad,
         efficiencyTrend, safety
    var id: String { rawValue }

    var title: String {
        switch self {
        case .load: return String(localized: "Belastungspunkte")
        case .workPerHeartbeat: return String(localized: "Leistung je Herzschlag")
        case .decoupling: return String(localized: "Puls-Drift")
        case .intensity: return String(localized: "Intensität")
        case .fade: return String(localized: "Leistungsabfall")
        case .recovery: return String(localized: "Erholungspuls")
        case .powerCurve: return String(localized: "Leistungskurve")
        case .freshness: return String(localized: "Frische")
        case .weeklyLoad: return String(localized: "Belastungspunkte je Woche")
        case .efficiencyTrend: return String(localized: "Leistung je Herzschlag in der Grundlage")
        case .safety: return String(localized: "Sicherheit")
        }
    }

    var paragraphs: [String] {
        let warmup = MetricsFormat.integer(AdvancedMetrics.decouplingWarmup / 60)
        switch self {
        case .load:
            return [String(localized: "Belastungspunkte fassen Dauer und Härte einer Fahrt in einer Zahl zusammen: Stunden × (gewichtete Leistung ÷ Schwelle)² × 100. Eine Stunde an der Schwelle ergibt 100 Punkte."),
                    String(localized: "Unter 150 Punkten erholst du dich meist bis zum nächsten Tag, darüber bleibt oft eine Restermüdung."),
                    MetricsText.analogyNote]
        case .workPerHeartbeat:
            return [String(localized: "Wie viel Arbeit dein Herz je Schlag ermöglicht: gewichtete Leistung × 60 ÷ mittlerer Puls, in Joule."),
                    String(localized: "Verglichen wird nur mit deinen eigenen gleichmässigen, lockeren Fahrten ab 20 Minuten aus den letzten 90 Tagen, und erst ab 3 solchen Fahrten."),
                    String(localized: "Hitze, wenig Schlaf, ein Infekt oder Koffein verschieben den Wert. Unterschiede unter 5 % gelten als gleich."),
                    MetricsText.strapNote]
        case .decoupling:
            return [String(localized: "Puls-Drift vergleicht Leistung zu Puls in der ersten und der zweiten Hälfte einer gleichmässigen Fahrt. Die ersten \(warmup) Minuten (Einrudern) und Pausen zählen nicht; ausgewertet werden mindestens 20 Minuten unter 90 % deiner Schwelle."),
                    String(localized: "Unter 5 % gilt als gut, 5–10 % als mittel, über 10 % ist der Puls deutlich gestiegen. Häufige Gründe: Tempo für heute zu hoch, warmer Raum, zu wenig getrunken, müde."),
                    MetricsText.analogyNote, MetricsText.strapNote]
        case .intensity:
            return [String(localized: "Zeit in drei Bereichen: locker (unter 75 % der Schwelle bzw. Pulszone 1–2), mittel (75–102 % bzw. Zone 3–4) und hart (darüber bzw. Zone 5)."),
                    String(localized: "In Intervallen zählt das Ziel der Phase, weil der Puls der Leistung nachläuft. Einheiten, die nach Puls gesteuert werden, zählen nach Puls."),
                    String(localized: "Ist dein Maximalpuls nur geschätzt, sind die Pulszonen ungefähr (etwa ± 10 Schläge).")]
        case .fade:
            return [String(localized: "Leistung der letzten gegenüber der ersten fertigen Wiederholung. Unter 5 % gilt als gut eingeteilt, über 10 % war der Anfang für heute zu schnell."),
                    String(localized: "Das ist ein Faustwert von Trainerinnen und Trainern, kein Messwert der Fitness.")]
        case .recovery:
            return [String(localized: "Wie stark dein Puls in der ersten Minute nach einer harten Belastung fällt. Gezählt werden nur Pausen von mindestens 60 Sekunden nach harten Phasen."),
                    String(localized: "Der Wert hängt vom Puls davor, vom Weiterrudern in der Pause und vom Sensor ab. Vergleiche ihn nur mit deinen eigenen Werten – er ist kein medizinischer Wert."),
                    MetricsText.strapNote]
        case .powerCurve:
            return [String(localized: "Beste Durchschnittsleistung je Dauer im gewählten Zeitraum, dazu derselbe Zeitraum ein Jahr früher."),
                    String(localized: "Die 2000-m-Prognose rechnet aus dem Bestwert zwischen 3 und 60 Minuten hoch, der die höchste Schwelle ergibt. Sie stimmt nur, wenn dieser Wert eine echte Maximalleistung war; sonst ist sie zu langsam. Testtagesform und Modell streuen zusammen etwa ± 5 %.")]
        case .freshness:
            return [String(localized: "Trainingsstand: Mittel deiner täglichen Belastungspunkte über etwa 6 Wochen. Ermüdung: dasselbe über 7 Tage. Frische: Trainingsstand minus Ermüdung vom Vortag."),
                    String(localized: "Unter −10 bist du müde, zwischen −10 und +10 im Training, über +10 frisch."),
                    String(localized: "Zählt nur Fahrten auf dem Rudergerät. Das Modell kennt weder Schlaf noch Stress oder Krankheit und sagt nichts über Verletzungen."),
                    MetricsText.analogyNote]
        case .weeklyLoad:
            return [String(localized: "Belastungspunkte je Kalenderwoche. Die Punkte jeder Fahrt sind nach ihrem Zeitanteil auf locker, mittel und hart verteilt."),
                    String(localized: "Der Anteil unter dem Diagramm rechnet nach Zeit. Ob mehr lockere oder mehr mittlere Einheiten besser sind, ist bei Ruderinnen und Ruderern nicht eindeutig belegt."),
                    String(localized: "Zählt nur Fahrten auf dem Rudergerät.")]
        case .efficiencyTrend:
            return [String(localized: "Leistung je Herzschlag (Joule) in gleichmässigen, lockeren Fahrten ab 20 Minuten mit Brustgurt. Ein Trend wird erst ab 6 solchen Fahrten gewertet."),
                    String(localized: "Hitze, schlechter Schlaf oder Krankheit drücken den Wert – einzelne Ausreisser nicht überbewerten."),
                    MetricsText.strapNote]
        case .safety:
            return [MetricsText.safetyLong, MetricsText.strapNote, MetricsText.analogyNote]
        }
    }
}

struct MetricInfoSheet: View {
    let info: MetricInfo
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.m) {
                    ForEach(Array(info.paragraphs.enumerated()), id: \.offset) { _, p in
                        Text(p).font(.body).foregroundStyle(Theme.text).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(DS.Space.l)
                .frame(maxWidth: 700, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .dsSheetChrome(info.title) { dismiss() }
        }
        .presentationDetents([.medium, .large])
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Texte

enum MetricsText {
    static var safetyShort: String {
        String(localized: "Trainingshilfe, keine medizinische Auswertung. Bei Brustschmerz, Atemnot, Herzstolpern oder Schwindel: Training abbrechen, ärztlich abklären; bei anhaltendem Brustschmerz Notruf 144 / 112. Puls-Werte brauchen einen Brustgurt; mit pulssenkenden Medikamenten (z. B. Betablocker) die Puls-Kennzahlen ausschalten.")
    }

    static var safetyLong: String {
        String(localized: "Kennzahlen sind Trainingshilfen, keine medizinische Auswertung. Brich das Training ab und lass dich ärztlich untersuchen bei Brustschmerz, Atemnot, die nicht zur Belastung passt, Herzstolpern, Schwindel oder Ohnmachtsgefühl. Bei anhaltendem Brustschmerz den Notruf wählen (144 / 112).")
    }

    static var strapNote: String {
        String(localized: "Puls-Werte brauchen einen Brustgurt; Sensoren am Handgelenk messen beim Rudern oft die Schlagzahl statt des Pulses. Nimmst du Medikamente, die den Puls senken (z. B. Betablocker), schalte die Puls-Kennzahlen in den Einstellungen unter Profil aus.")
    }

    static var unreliableNote: String {
        String(localized: "Puls unplausibel (Uhr misst evtl. die Schlagzahl): Puls-Kennzahlen dieser Fahrt sind ausgeblendet. Ein Brustgurt ist genauer.")
    }

    static var analogyNote: String {
        String(localized: "Die Grenzwerte stammen aus Radsport und Laufen und gelten fürs Rudern nur als Anhalt.")
    }

    /// Grund, warum eine Kennzahl fehlt (Satzteil in Klammern)
    static func reason(_ r: MetricUnavailable) -> String {
        switch r {
        case .tooShort: return String(localized: "Fahrt zu kurz")
        case .noHeartRate: return String(localized: "kein Brustgurt oder zu wenig Puls")
        case .noThreshold: return String(localized: "keine Schwelle gesetzt")
        case .notSteady: return String(localized: "Leistung zu ungleichmässig")
        case .tooIntense: return String(localized: "zu hart für diese Auswertung, über 90 % der Schwelle")
        case .structuredWorkout: return String(localized: "nur bei freien Fahrten")
        case .tooShortDistance: return String(localized: "Strecke unter 1000 m")
        case .noStrokeRate: return String(localized: "keine Schlagzahl aufgezeichnet")
        case .noRecoveryPause: return String(localized: "keine Pause von 60 s nach harter Belastung")
        case .noZones: return String(localized: "keine Pulszonen bekannt")
        case .notEnoughEfforts: return String(localized: "zu wenige Bestwerte")
        case .noIntervals: return String(localized: "kein Intervallprogramm")
        case .heartRateDisabled: return String(localized: "Puls-Kennzahlen ausgeschaltet")
        case .heartRateUnreliable: return String(localized: "Puls unplausibel – Uhr misst evtl. die Schlagzahl")
        }
    }

    /// „Nicht berechnet: Puls-Drift (Fahrt zu kurz).“
    static func notComputed(_ name: String, _ r: MetricUnavailable) -> String {
        let why = reason(r)
        return String(localized: "Nicht berechnet: \(name) (\(why)).")
    }
}

// MARK: - Formate

enum MetricsFormat {
    /// ganze Zahl („48“)
    static func integer(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0))) }

    /// eine Nachkommastelle („2,3“)
    static func decimal(_ v: Double) -> String { (abs(v) < 0.05 ? 0 : v).formatted(.number.precision(.fractionLength(1))) }

    /// Anteil 0…1 als ganze Prozent ohne Zeichen („69“)
    static func percentNumber(_ share: Double) -> String { integer(share * 100) }

    /// mit Vorzeichen („+5“, „−3“; Minus als Typografie-Minus)
    static func signed(_ v: Double, digits: Int = 0) -> String {
        let n = abs(v).formatted(.number.precision(.fractionLength(digits)))
        let rounded = (abs(v) * pow(10, Double(digits))).rounded() == 0
        if rounded { return n }
        return (v > 0 ? "+" : "−") + n
    }

    /// „locker 94 %“
    static func areaShare(_ label: String, _ share: Double) -> String {
        let pctStr = percentNumber(share)
        return String(localized: "\(label) \(pctStr) %")
    }

    /// Dauer einer Leistungskurve („10 s“, „4 min“, „60 min“)
    static func curveDuration(_ s: Double) -> String {
        if s < 60 {
            let secStr = integer(s)
            return String(localized: "\(secStr) s")
        }
        let minStr = integer(s / 60)
        return String(localized: "\(minStr) min")
    }

    /// Datum kurz („29.11.“)
    static func shortDate(_ d: Date) -> String { d.formatted(.dateTime.day().month(.defaultDigits)) }
}

// MARK: - Diagrammbeschreibung für VoiceOver

/// Einfache Beschreibung für `accessibilityChartDescriptor`: Kategorien auf der x-Achse, eine oder mehrere Reihen
struct SimpleChartDescriptor: AXChartDescriptorRepresentable {
    struct Series {
        let name: String
        let values: [(label: String, value: Double)]
    }

    let title: String
    let summary: String
    let xTitle: String
    let yTitle: String
    let series: [Series]

    func makeChartDescriptor() -> AXChartDescriptor {
        let labels = series.first?.values.map { $0.label } ?? []
        let all = series.flatMap { s in s.values.map { $0.value } }
        let lo = all.min() ?? 0, hi = max(all.max() ?? 1, lo + 1)
        let x = AXCategoricalDataAxisDescriptor(title: xTitle, categoryOrder: labels)
        let y = AXNumericDataAxisDescriptor(title: yTitle, range: lo...hi, gridlinePositions: []) { v in
            MetricsFormat.decimal(v)
        }
        let data = series.map { s in
            AXDataSeriesDescriptor(name: s.name, isContinuous: false,
                                   dataPoints: s.values.map { AXDataPoint(x: $0.label, y: $0.value) })
        }
        return AXChartDescriptor(title: title, summary: summary, xAxis: x, yAxis: y, additionalAxes: [], series: data)
    }
}
