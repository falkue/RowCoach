import SwiftUI
import RowCoachKit

/// Einstellungen → „iCloud-Synchronisation“ (Dev-Fassung; ersetzt die frühere Ansicht „Konto & Synchronisation“,
/// docs/SYNC.md „iCloud (CloudKit)“). Schalter (Standard aus), Status, „Jetzt abgleichen“, Löschen der iCloud-Daten.
/// Vor dem Einschalten fragt die App iCloud nicht an.
struct ICloudSyncSection: View {
    @State private var sync = ICloudSyncController.shared
    @State private var confirmDelete = false

    var body: some View {
        Section {
            Toggle("Mit iCloud synchronisieren", isOn: Binding(
                get: { sync.enabled },
                set: { on in Task { await sync.setEnabled(on) } }))
            LabeledContent("Status") {
                HStack(spacing: DS.Space.s) {
                    if sync.isWorking { ProgressView() }
                    Text(sync.statusText)
                        .foregroundStyle(sync.problem == nil ? Theme.text2 : Theme.warn)
                }
            }
            if let hint = sync.problemHint {
                Text(hint)
                    .font(.footnote)
                    .foregroundStyle(Theme.text2)
            }
            if sync.enabled {
                if sync.pendingRides > 0 {
                    LabeledContent("Ausstehende Fahrten", value: "\(sync.pendingRides)")
                }
                Button("Jetzt abgleichen") { Task { await sync.syncNow() } }
                    .disabled(sync.isWorking)
                    .foregroundStyle(Theme.link)
                Button("Daten in iCloud löschen", role: .destructive) { confirmDelete = true }
                    .disabled(sync.isWorking)
            }
            if let info = sync.infoMessage {
                Text(info)
                    .font(.footnote)
                    .foregroundStyle(Theme.text2)
            }
        } header: {
            Text("iCloud-Synchronisation")
        } footer: {
            Text("Fahrten, Profil und Einstellungen gleichen sich über deine private iCloud zwischen deinen Apple-Geräten ab. Nur du hast Zugriff, auch wir nicht. Gesundheitsdaten wie Puls und Körpergewicht bleiben auf dem Gerät und in Apple Health.")
        }
        .confirmationDialog("Daten in iCloud löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("In iCloud löschen", role: .destructive) { Task { await sync.deleteICloudData() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Fahrten, Profil und Einstellungen werden aus deiner iCloud entfernt. Auf diesem Gerät bleibt alles erhalten. Die Synchronisation wird ausgeschaltet; deine anderen Geräte schalten sie beim nächsten Abgleich ebenfalls aus.")
        }
    }
}
