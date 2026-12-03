import SwiftUI
import RowCoachKit

/// Prüfungen vor dem Start eines Programms (`RootView.nextStartGate`, docs/schwelle/SPEC.md 9.1)
enum StartGate: Hashable {
    /// Gesundheitsfragen (erstmals oder abgelaufen)
    case health
    /// maximaler Test bei einem Ja ohne ärztliche Freigabe: kein Start
    case blocked
    /// Ja ohne Freigabe vor einem harten Programm: lockere Einheit empfehlen
    case easyAdvice
    /// Tagesbefinden vor einem Test
    case daily
    /// puls-geführtes Programm ohne Puls
    case strap
    /// kein Rudergerät verbunden und keine Demo (App-Review 29.11.2026: „Los“ ohne Gerät führte in eine stehende
    /// Szene ohne Ausweg) – Demo anbieten
    case rower
}

enum StartSafetySettings {
    /// Hinweis auf ärztliche Rücksprache bei der Frage nach dem Tagesbefinden schon gezeigt (einmalig)
    static let doctorHintShownKey = "safety.testDoctorHintShown"
}

/// „Heisser Tag? Puls-Variante wählen“ (docs/plans-new/puls.md, Hitze-Programme): unter einem lockeren bzw.
/// puls-geführten Programm die Hitze-Variante ähnlicher Dauer. Nur im Sommerhalbjahr (die App kennt kein Wetter);
/// Südhalbkugel nach der Region der Spracheinstellung.
struct HeatVariantOption: View {
    let plan: WorkoutPlan
    let best2k: Double
    /// Hitze-Variante gewählt
    let onChoose: (WorkoutPlan) -> Void

    private var variant: WorkoutPlan? {
        guard HeatVariant.isSummer(Date(), region: Locale.current.region?.identifier) else { return nil }
        return HeatVariant.variant(for: plan, in: PlanLibrary.plans, best2k: best2k)
    }

    var body: some View {
        if let v = variant {
            Button { onChoose(v) } label: {
                HStack(spacing: DS.Space.s) {
                    Image(systemName: "sun.max.fill").foregroundStyle(Theme.warn)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Heisser Tag? Puls-Variante wählen").font(.subheadline.weight(.semibold))
                        Text(verbatim: v.shortName + " · " + PlanFormat.planLength(v, best2k: best2k))
                            .font(.footnote)
                            .foregroundStyle(Theme.text2)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.text2)
                }
                .padding(DS.Space.m)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Puls führt, das Tempo darf an warmen Tagen sinken."))
        }
    }
}
