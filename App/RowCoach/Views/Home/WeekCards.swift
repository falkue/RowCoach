import SwiftUI
import RowCoachKit

/// Ruhige dunkle Karte des Startbildschirms
struct HomeCard: ViewModifier {
    var padding: CGFloat = 28
    var cornerRadius: CGFloat = 26
    /// Karte nimmt die ganze angebotene Höhe (rechte Spalte auf dem iPad)
    var fillsHeight = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil, alignment: .topLeading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).stroke(Theme.cardStroke))
    }
}

extension View {
    func homeCard(padding: CGFloat = 28, cornerRadius: CGFloat = 26, fillsHeight: Bool = false) -> some View {
        modifier(HomeCard(padding: padding, cornerRadius: cornerRadius, fillsHeight: fillsHeight))
    }
}

/// Kopf des Startbildschirms rechts: „PM5 bereit“ bzw. „PM5 nicht verbunden“ und der Puls, falls verbunden.
/// Eigene Ansicht, damit nur sie mit jedem Pulswert neu zeichnet.
struct DeviceStatusChips: View {
    var compact = false
    @Environment(DeviceManager.self) private var devices

    init(compact: Bool = false) {
        self.compact = compact
    }

    private var pm5Text: String {
        if devices.simulatorActive { return String(localized: "Demo") }
        if devices.rowerKind == .ftms {
            // FTMS-Rudergerät (Beta): neutral „Rudergerät“ statt „PM5“
            switch devices.pm5State {
            case .connected: return compact ? String(localized: "Ruder") : String(localized: "Rudergerät bereit")
            case .scanning, .connecting: return compact ? String(localized: "Ruder …") : String(localized: "Rudergerät verbindet …")
            case .idle: return compact ? String(localized: "Ruder aus") : String(localized: "Rudergerät nicht verbunden")
            }
        }
        switch devices.pm5State {
        case .connected: return compact ? "PM5" : String(localized: "PM5 bereit")
        case .scanning, .connecting: return compact ? "PM5 …" : String(localized: "PM5 verbindet …")
        case .idle: return compact ? String(localized: "PM5 aus") : String(localized: "PM5 nicht verbunden")
        }
    }

    private var pm5Ready: Bool { devices.simulatorActive || devices.pm5State == .connected }

    private var heartRate: Int? {
        guard devices.strapState == .connected || devices.simulatorActive else { return nil }
        return devices.snapshot.heartRate
    }

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(pm5Ready ? Theme.ok : Color.white.opacity(0.35)).frame(width: 10, height: 10)
                Text(pm5Text)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: compact ? 38 : 46)
            .background(Color.white.opacity(0.08), in: Capsule())
            if let hr = heartRate {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill").foregroundStyle(Theme.bad)
                    Text("\(hr)").monospacedDigit()
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: compact ? 38 : 46)
                .background(Color.white.opacity(0.08), in: Capsule())
                .accessibilityLabel("Puls \(hr)")
            }
        }
        .font(.system(size: compact ? 15 : 18, weight: .semibold))
        .foregroundStyle(.white)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityText))
    }

    private var accessibilityText: String {
        if let hr = heartRate { return String(localized: "\(pm5Text), Puls \(hr)") }
        return pm5Text
    }
}

/// Geplante Rudertage der angezeigten Woche (Falk 30.11.2026: „ich sehe nicht, wann das Programm die Rudertage
/// eingeplant hat“): Einheiten des aktiven Programms, ohne Programm die Wunschtage („Wann ruderst du?“).
struct WeekPlan: Equatable {
    struct Entry: Equatable, Identifiable {
        let id: String
        let date: Date
        /// 0 = Montag … 6 = Sonntag
        let dayIndex: Int
        let planId: String
        let intensity: PlanIntensity
        let done: Bool
        let event: Bool
        let optional: Bool
        /// Test oder Wettkampf (Fahne): Ereignis des Programms oder ein Testprogramm
        var isTest: Bool { event || TrainingProgramEngine.isTestPlan(planId) }
    }

    var programName: String?
    var week = 0
    var weeks = 0
    var paused = false
    var entries: [Entry] = []
    /// Wunschtage, nur ohne Programm (0 = Montag … 6 = Sonntag)
    var wishDays: Set<Int> = []

    var isEmpty: Bool { entries.isEmpty && wishDays.isEmpty && programName == nil }

    /// Einheiten der Woche ab `weekStart` (Montag); nil, wenn es nichts Geplantes gibt
    static func make(agenda: ProgramAgenda?, wishDays: Set<Weekday>, weekStart: Date,
                     calendar: Calendar = TrainingCalendar.swiss()) -> WeekPlan? {
        let start = calendar.startOfDay(for: weekStart)
        func index(_ date: Date) -> Int? {
            guard let d = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day,
                  (0..<7).contains(d) else { return nil }
            return d
        }
        if let agenda {
            var plan = WeekPlan(programName: agenda.programName, week: agenda.week, weeks: agenda.weeks,
                                paused: agenda.paused)
            var seen = Set<String>()
            for day in agenda.days.sorted(by: { $0.date < $1.date }) {
                guard let i = index(day.date), seen.insert(day.sessionId).inserted else { continue }
                plan.entries.append(Entry(id: day.sessionId, date: day.date, dayIndex: i, planId: day.planId,
                                          intensity: day.intensity, done: day.done, event: day.event,
                                          optional: day.optional))
            }
            return plan
        }
        guard !wishDays.isEmpty else { return nil }
        return WeekPlan(wishDays: Set(wishDays.map { $0.rawValue - 1 }))
    }

    /// wichtigste Einheit des Tages (offen vor erledigt, Pflicht vor freiwillig, härter vor leichter)
    func entry(day i: Int) -> Entry? {
        entries.filter { $0.dayIndex == i }.min { a, b in
            if a.done != b.done { return !a.done }
            if a.optional != b.optional { return !a.optional }
            return a.intensity > b.intensity
        }
    }
}

/// Wochenansicht (Sheet hinter „Diese Woche“): Tage Mo–So nach Stufe, Minuten und km mit dem Schnitt der
/// 4 Vorwochen, Wochenserie mit Joker, Balken leicht/mittel/hart über 28 Tage.
struct WeekCard: View {
    let stats: TrainingStats
    var compact = false
    /// geplante Tage (Programm bzw. Wunschtage); nil = nur Gerudertes
    var plan: WeekPlan? = nil
    @AppStorage(TrainingSettings.best2kKey) private var best2k = PaceTargets.defaultBest2k

    private static var dayNames: [String] { WeekdayNames.short }

    var body: some View {
        if compact { compactBody } else { wideBody }
    }

    private var wideBody: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text("Diese Woche").font(.system(size: 30, weight: .semibold))
                Spacer()
            }
            dayDots(size: 34)
            if let plan, !plan.isEmpty { planSection(plan) }
            if stats.isEmpty {
                Text("Hier siehst du deine Woche, sobald du gerudert hast.")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    if stats.week.isFreshWeek {
                        // nach dem Wochenwechsel freundlich statt „0 min“
                        Text("Neue Woche").font(.system(size: 34, weight: .bold))
                        Text(lastWeekLine).font(.system(size: 17)).foregroundStyle(.white.opacity(0.85))
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(HomeFormat.minutes(stats.week.minutes)).font(Theme.number(54, weight: .bold))
                            Text("min").font(.system(size: 22, weight: .medium)).foregroundStyle(Theme.secondaryText)
                            Spacer().frame(width: 24)
                            Text(HomeFormat.km(stats.week.distance)).font(Theme.number(26, weight: .semibold))
                        }
                    }
                    if let avg = stats.week.previousAverageMinutes {
                        Text("Ø der 4 Wochen davor: \(Int(avg.rounded())) min pro Woche")
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                streakBox(size: 18)
            }
            Divider().overlay(Color.white.opacity(0.1))
            distribution(compact: false)
        }
        .homeCard()
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Diese Woche").font(.system(size: 22, weight: .semibold))
                Spacer()
                if stats.week.isFreshWeek {
                    Text("Neue Woche · letzte: \(Int(stats.week.lastWeekMinutes.rounded())) min")
                        .font(.system(size: 17).monospacedDigit())
                        .foregroundStyle(Theme.secondaryText)
                } else if !stats.isEmpty {
                    Group {
                        if let avg = stats.week.previousAverageMinutes {
                            Text("\(Int(stats.week.minutes.rounded())) min · Ø \(Int(avg.rounded()))")
                        } else {
                            Text("\(Int(stats.week.minutes.rounded())) min")
                        }
                    }
                    .font(.system(size: 17).monospacedDigit())
                    .foregroundStyle(Theme.secondaryText)
                }
            }
            dayDots(size: 32)
            if stats.isEmpty {
                Text("Hier siehst du deine Woche, sobald du gerudert hast.")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.secondaryText)
            } else {
                streakBox(size: 15)
            }
            distribution(compact: true)
        }
        .homeCard(padding: 18, cornerRadius: 22)
    }

    private func dayDots(size: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(stats.week.days.enumerated()), id: \.offset) { i, day in
                VStack(spacing: 8) {
                    DayCircle(day: day, planned: plan?.entry(day: i), wish: plan?.wishDays.contains(i) == true, size: size)
                    Text(Self.dayNames[i])
                        .font(.system(size: size >= 34 ? 16 : 14, weight: day.isToday ? .bold : .regular))
                        .foregroundStyle(day.isToday ? Color.white : Theme.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(dayLabel(i, day))
            }
        }
    }

    /// „Letzte Woche: 3 Fahrten, 70 min“ (ohne Fahrt neutral „Letzte Woche: Pause“)
    private var lastWeekLine: String {
        let w = stats.week
        guard w.lastWeekSessions > 0 else { return String(localized: "Letzte Woche: Pause") }
        return String(localized: "Letzte Woche: \(w.lastWeekSessions) Fahrten, \(Int(w.lastWeekMinutes.rounded())) min")
    }

    private func dayLabel(_ i: Int, _ day: TrainingStats.Day) -> String {
        let name = WeekdayNames.full[i]
        let planned = plan?.entry(day: i).map { ProgramFormat.sessionName($0.planId) }
        guard let level = day.level else {
            if let planned { return String(localized: "\(name): geplant \(planned)") }
            if plan?.wishDays.contains(i) == true { return String(localized: "\(name): Wunschtag") }
            return String(localized: "\(name): keine Fahrt")
        }
        return String(localized: "\(name): \(level.title), \(Int(day.minutes.rounded())) Minuten")
    }

    // MARK: Plan der Woche

    /// Liste der geplanten Einheiten (Programm) bzw. Hinweis auf die Wunschtage
    @ViewBuilder
    private func planSection(_ plan: WeekPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let name = plan.programName {
                // Name über die volle Breite, Woche darunter (sonst „Wintergrundla-ge“ mitten im Wort, Mac-Test 30.11.)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: "calendar").foregroundStyle(Theme.secondaryText)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name).font(.system(size: 17, weight: .semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        if plan.paused {
                            Text("ruht").font(.system(size: 15)).foregroundStyle(Theme.secondaryText)
                        } else if plan.weeks > 0 {
                            Text("Woche \(Int(plan.week)) von \(plan.weeks)")
                                .font(.system(size: 15).monospacedDigit())
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    Spacer(minLength: 0)
                }
                if plan.entries.isEmpty {
                    Text(plan.paused ? String(localized: "Der Plan ruht – diese Woche ist nichts eingeplant.")
                         : String(localized: "Diese Woche ist nichts eingeplant."))
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    VStack(spacing: 0) {
                        ForEach(plan.entries) { e in planRow(e) }
                    }
                    .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            } else {
                Text("Punkt = dein Wunschtag (Einstellungen → Motivation)")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func planDetail(_ e: WeekPlan.Entry) -> String {
        if e.optional { return String(localized: "\(e.intensity.label) · freiwillig") }
        let length = ProgramFormat.sessionLength(e.planId, best2k: best2k)
        return length.isEmpty ? e.intensity.label : "\(e.intensity.label) · \(length)"
    }

    private func planRow(_ e: WeekPlan.Entry) -> some View {
        let isToday = TrainingCalendar.swiss().isDateInToday(e.date)
        let missed = !isToday && !e.done && e.date < Date()
        let color = Theme.levelColor(e.intensity.level)
        return HStack(spacing: 12) {
            Text(WeekdayNames.short[e.dayIndex])
                .font(.system(size: 16, weight: isToday ? .bold : .medium))
                .foregroundStyle(isToday ? Color.white : Theme.secondaryText)
                .frame(width: 40, alignment: .leading)
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if e.isTest { Image(systemName: "flag.fill").font(.system(size: 13)).foregroundStyle(color) }
                    Text(ProgramFormat.sessionName(e.planId))
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(planDetail(e))
                    .font(.system(size: 14).monospacedDigit())
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if e.done {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(Theme.ok)
                    .accessibilityLabel(Text("erledigt"))
            } else if isToday {
                Text("Heute")
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(color.opacity(0.25), in: Capsule())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .opacity(missed ? 0.55 : 1)
        .accessibilityElement(children: .combine)
    }

    /// Wochenserie ohne Schuldgefühl: nie „Serie verloren“, nur was läuft
    private func streakBox(size: CGFloat) -> some View {
        let s = stats.streak
        // Fahrten oder Minuten, Pause (Motivation/MotivationSettings.swift)
        let main = StreakText.main(s)
        let joker: String? = s.jokerUsedLastWeek ? String(localized: "Joker hat letzte Woche gezählt")
            : (s.weeks > 0 ? (s.jokerAvailable ? String(localized: "Joker frei") : String(localized: "Joker eingesetzt")) : nil)
        return HStack(spacing: 12) {
            Image(systemName: s.weeks > 0 ? "star.fill" : "star")
                .foregroundStyle(Theme.warn)
            VStack(alignment: .leading, spacing: 2) {
                Text(main).font(.system(size: size, weight: .semibold))
                if let joker {
                    Text(joker).font(.system(size: size - 3)).foregroundStyle(Theme.secondaryText)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func distribution(compact: Bool) -> some View {
        let d = stats.distribution
        VStack(alignment: .leading, spacing: compact ? 8 : 12) {
            if !compact {
                HStack(alignment: .firstTextBaseline) {
                    Text("Leicht und hart").font(.system(size: 22, weight: .semibold))
                    Spacer()
                    Text("letzte 28 Tage").font(.system(size: 16)).foregroundStyle(Theme.secondaryText)
                }
            }
            if d.isMeaningful {
                GeometryReader { g in
                    HStack(spacing: 2) {
                        Capsule().fill(Theme.levelColor(.easy)).frame(width: max(g.size.width * d.easyShare - 2, 0))
                        if d.moderateShare > 0 {
                            Rectangle().fill(Theme.levelColor(.moderate)).frame(width: max(g.size.width * d.moderateShare - 2, 2))
                        }
                        if d.hardShare > 0 {
                            Capsule().fill(Theme.levelColor(.hard)).frame(width: max(g.size.width * d.hardShare - 2, 2))
                        }
                    }
                }
                .frame(height: compact ? 10 : 16)
                .accessibilityHidden(true)
                if !compact {
                    HStack(spacing: 18) {
                        legend(.easy, d.easyShare)
                        legend(.moderate, d.moderateShare)
                        legend(.hard, d.hardShare)
                    }
                    .font(.system(size: 17, weight: .medium))
                    Text("\(d.hardSessions) von \(d.sessions) Einheiten hart · Ziel etwa 80/20")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    Text("28 Tage: \(pct(d.easyShare)) leicht · \(pct(d.hardShare)) hart")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.secondaryText)
                }
            } else {
                Text("Noch zu wenig Daten – ab \(TrainingStats.Distribution.minimumSessions) Fahrten mit Puls.")
                    .font(.system(size: compact ? 14 : 16))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func pct(_ share: Double) -> String { share.formatted(.percent.precision(.fractionLength(0))) }

    private func legend(_ level: IntensityLevel, _ share: Double) -> some View {
        HStack(spacing: 6) {
            Circle().fill(Theme.levelColor(level)).frame(width: 10, height: 10)
            Text("\(pct(share)) \(level.title)")
        }
    }
}

/// Punkte Mo–So, eingefärbt nach der härtesten Einheit des Tages; heute umrandet
struct WeekDots: View {
    let week: TrainingStats.Week
    var size: CGFloat = 40
    /// geplante Tage (Programm bzw. Wunschtage); nil = nur Gerudertes
    var plan: WeekPlan? = nil

    private static var names: [String] { WeekdayNames.short }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(week.days.enumerated()), id: \.offset) { i, day in
                VStack(spacing: 8) {
                    DayCircle(day: day, planned: plan?.entry(day: i), wish: plan?.wishDays.contains(i) == true, size: size)
                    Text(Self.names[i])
                        .font(.system(size: size > 36 ? 18 : 15, weight: day.isToday ? .bold : .regular))
                        .foregroundStyle(day.isToday ? Color.white : Theme.secondaryText)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fahrten an \(week.days.filter { $0.level != nil }.count) von 7 Tagen")
    }
}

/// Ein Tag der Wochenpunkte: gerudert = gefüllt in der Farbe der härtesten Einheit (Haken, wenn damit eine geplante
/// Einheit erledigt ist); geplant = Ring in der Farbe der Stufe (gestrichelt = freiwillig, Fahne = Test, blass =
/// vorbei); Wunschtag = kleiner Punkt; heute zusätzlich weiss umrandet.
struct DayCircle: View {
    let day: TrainingStats.Day
    var planned: WeekPlan.Entry? = nil
    var wish = false
    let size: CGFloat

    var body: some View {
        ZStack {
            if let level = day.level {
                Circle().fill(Theme.levelColor(level))
                if planned?.done == true {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.4, weight: .bold))
                        .foregroundStyle(.white)
                }
            } else if let planned {
                let past = !day.isToday && !day.isFuture
                let color = Theme.levelColor(planned.intensity.level)
                Circle().fill(color.opacity(past ? 0.06 : 0.18))
                Circle().stroke(color.opacity(past ? 0.35 : 1),
                                style: StrokeStyle(lineWidth: 3, dash: planned.optional ? [4, 4] : []))
                if planned.isTest {
                    Image(systemName: "flag.fill")
                        .font(.system(size: size * 0.36, weight: .semibold))
                        .foregroundStyle(color.opacity(past ? 0.35 : 1))
                }
            } else {
                Circle().stroke(Color.white.opacity(0.22), lineWidth: 2)
                if wish {
                    Circle().fill(Color.white.opacity(0.55)).frame(width: size * 0.18, height: size * 0.18)
                }
            }
            if day.isToday {
                // heute umrandet (gestrichelt, solange noch keine Fahrt; aussen, wenn der Tag gefüllt oder geplant ist)
                let inner = day.level == nil && planned == nil
                Circle()
                    .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 2.5, dash: day.level == nil ? [5, 4] : []))
                    .padding(inner ? 0 : -4)
            }
        }
        .frame(width: size, height: size)
    }
}

/// „Diese Woche“ auf dem Startbildschirm: Punkte, „N von Ziel Fahrten“, klein die Serie ab 2 Wochen.
/// Antippen öffnet die Wochenansicht.
struct WeekSummaryCard: View {
    let stats: TrainingStats
    var compact = false
    /// geplante Tage (Programm bzw. Wunschtage)
    var plan: WeekPlan? = nil
    let onOpen: () -> Void

    private var countText: String {
        StreakText.count(stats.streak)
    }

    var body: some View {
        Button(action: onOpen) {
            if compact { compactBody } else { wideBody }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Wochenansicht öffnen")
    }

    private var wideBody: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Diese Woche").font(.system(size: 28, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
            WeekDots(week: stats.week, size: 34, plan: plan)
            if stats.isEmpty {
                Text("Hier siehst du deine Woche, sobald du gerudert hast.")
                    .font(.system(size: 19))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text(countText).font(.system(size: 30, weight: .bold))
                    secondLine.font(.system(size: 19))
                }
            }
            Spacer(minLength: 0)
        }
        .homeCard(padding: 28, cornerRadius: 28, fillsHeight: true)
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Diese Woche").font(.system(size: 21, weight: .semibold))
                Spacer()
                if !stats.isEmpty {
                    Text(StreakText.short(stats.streak))
                        .font(.system(size: 21, weight: .semibold).monospacedDigit())
                }
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
            WeekDots(week: stats.week, size: 32, plan: plan)
        }
        .homeCard(padding: 18, cornerRadius: 22)
    }

    /// Serie ab 2 Wochen, nach dem Wochenwechsel „Neue Woche“; sonst nichts
    @ViewBuilder
    private var secondLine: some View {
        if stats.week.isFreshWeek {
            Text("Neue Woche · letzte: \(stats.week.lastWeekSessions) Fahrten")
                .foregroundStyle(Theme.secondaryText)
        } else if stats.streak.weeks >= 2 {
            Label {
                Text("\(stats.streak.weeks) Wochen in Folge").foregroundStyle(Theme.secondaryText)
            } icon: {
                Image(systemName: "star.fill").foregroundStyle(Theme.warn)
            }
        }
    }
}

/// „Letzte Fahrt“ auf dem Startbildschirm: Luftbild, „Gestern · Utoquai“, „4000 m in 18:51“, Bestzeit nur wenn
/// positiv. Antippen öffnet die Fahrt im Verlauf.
struct LastRideSummaryCard: View {
    let stats: TrainingStats
    let course: Course?
    var compact = false
    let onOpen: () -> Void

    var body: some View {
        if let last = stats.lastRide {
            // ganze Karte tippbar (auch das Luftbild), öffnet das Fahrtdetail
            Group {
                if compact { compactRow(last) } else { wide(last) }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onOpen)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: Text("Fahrt öffnen"), onOpen)
            .accessibilityHint(Text("Fahrt im Verlauf öffnen"))
        } else {
            empty
        }
    }

    private func title(_ s: TrainingSession) -> String {
        let day = HomeFormat.relativeDay(s.start, now: stats.now)
        guard let t = s.courseTitle else { return day }
        return "\(day) · \(HomeFormat.courseShort(t))"
    }

    /// „4000 m in 18:51“
    private func line(_ s: TrainingSession) -> String {
        String(localized: "\(Format.distance(s.distance)) in \(Format.duration(s.activeDuration))")
    }

    private func best(_ last: TrainingStats.LastRide, short: Bool) -> some View {
        let faster = !short ? last.improvement.map { Int($0.rounded()) } : nil
        return Label {
            Group {
                if let faster { Text("Bestzeit, \(faster) s schneller") } else { Text("Bestzeit") }
            }
            .foregroundStyle(Theme.secondaryText)
        } icon: {
            Image(systemName: "star.fill").foregroundStyle(Theme.warn)
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let course {
            CourseMapPreview(course: course, coverWithImage: true, showsMarkers: false)
        } else {
            Theme.background
        }
    }

    private func wide(_ last: TrainingStats.LastRide) -> some View {
        let s = last.session
        return VStack(alignment: .leading, spacing: 0) {
            // Das Luftbild gibt Höhe ab, damit der Text nie abgeschnitten wird
            thumbnail
                .frame(minHeight: 0, maxHeight: .infinity)
                .frame(maxWidth: .infinity)
                .clipped()
                .layoutPriority(0)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("LETZTE FAHRT")
                        .font(.system(size: 14, weight: .bold)).tracking(2)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Theme.secondaryText)
                }
                Text(title(s)).font(.system(size: 28, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(line(s)).font(.system(size: 24).monospacedDigit())
                if last.isCourseBest {
                    best(last, short: false).font(.system(size: 19))
                }
            }
            .padding(28)
            .fixedSize(horizontal: false, vertical: true)
            .layoutPriority(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Theme.cardStroke))
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func compactRow(_ last: TrainingStats.LastRide) -> some View {
        let s = last.session
        return HStack(spacing: 14) {
            thumbnail
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title(s)).font(.system(size: 18, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Text(line(s)).font(.system(size: 16).monospacedDigit()).foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 8)
            if last.isCourseBest {
                best(last, short: true).font(.system(size: 15))
            }
        }
        .homeCard(padding: 14, cornerRadius: 22)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("LETZTE FAHRT")
                .font(.system(size: 14, weight: .bold)).tracking(2)
                .foregroundStyle(Theme.secondaryText)
            Text("Noch keine Fahrt")
                .font(.system(size: compact ? 20 : 28, weight: .bold))
            if !compact { Spacer(minLength: 0) }
        }
        .homeCard(padding: compact ? 16 : 32, cornerRadius: compact ? 22 : 28, fillsHeight: !compact)
    }
}

/// Wochenansicht als Sheet: alles, was nicht auf den Startbildschirm gehört
struct WeekDetailSheet: View {
    let stats: TrainingStats
    /// geplante Tage der Woche (Programm bzw. Wunschtage)
    var plan: WeekPlan? = nil
    /// „Alle Fahrten im Verlauf“ (springt in den Tab Verlauf)
    var onOpenHistory: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    init(stats: TrainingStats, plan: WeekPlan? = nil, onOpenHistory: (() -> Void)? = nil) {
        self.stats = stats
        self.plan = plan
        self.onOpenHistory = onOpenHistory
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.Space.m) {
                    WeekCard(stats: stats, plan: plan)
                    if let onOpenHistory {
                        Button(action: onOpenHistory) {
                            Label("Alle Fahrten im Verlauf", systemImage: "clock.arrow.circlepath")
                        }
                        .buttonStyle(SecondaryButtonStyle(compact: true))
                    }
                }
                .padding(24)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .dsSheetChrome(String(localized: "Diese Woche")) { dismiss() }
        }
    }
}

/// Wochentage Montag bis Sonntag in der Sprache der App
enum WeekdayNames {
    private static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = .current
        return c
    }

    /// Montag zuerst (die Symbole des Kalenders beginnen mit Sonntag)
    private static func mondayFirst(_ s: [String]) -> [String] {
        s.count == 7 ? Array(s[1...]) + [s[0]] : s
    }

    /// „Mo“, „Di“ … bzw. „Mon“, „Tue“ …
    static var short: [String] { mondayFirst(calendar.shortStandaloneWeekdaySymbols) }
    /// „Montag“ … bzw. „Monday“ …
    static var full: [String] { mondayFirst(calendar.standaloneWeekdaySymbols) }
}
