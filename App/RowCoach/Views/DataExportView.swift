import SwiftUI
import SwiftData
import RowCoachKit

/// Einstellungen → Daten → „Daten exportieren“ (docs/EXPORT.md): alle gespeicherten Daten als ZIP-Datei mit
/// Dokumentation für andere Programme und KI-Assistenten. Rein lokal; danach Teilen-Blatt (Dateien, AirDrop, Mail).
struct DataExportView: View {
    @Environment(\.modelContext) private var context
    @Environment(CourseLibrary.self) private var library
    @State private var model = DataExportModel()

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Text("Eine ZIP-Datei mit allen Fahrten (Zusammenfassung, Zwischenzeiten, Phasen, Sekundenwerte), deinem Profil, allen Einstellungen, Schwelle und Pulszonen, dem Trainingsplan und deinen Bestmarken.")
                Text("Dazu eine Beschreibung jedes Felds, damit andere Programme, Tabellen und KI-Assistenten die Daten richtig lesen. Für Strava, Garmin Connect und TrainingPeaks liegt jede Fahrt zusätzlich als TCX-Datei bei.")
                    .foregroundStyle(Theme.text2)
            }
            .font(.callout)

            Section {
                Picker("Zeitraum", selection: $model.period) {
                    Text("Alles").tag(ExportOptions.Period.all)
                    Text("Letzte 12 Monate").tag(ExportOptions.Period.lastYear)
                }
                Toggle("Sekundenwerte einschliessen", isOn: $model.includeSamples)
                Toggle("Demo- und Simulatorfahrten einschliessen", isOn: $model.includeDemoAndSimulator)
            } header: {
                Text("Optionen")
            } footer: {
                Text("Sekundenwerte machen die Datei grösser; ohne sie fehlen die CSV- und TCX-Dateien je Fahrt. Demo- und Simulatorfahrten sind im Export als solche markiert.")
            }
            .disabled(model.isRunning)

            Section {
                actionRows
            } footer: {
                Text("Die Datei enthält Gesundheitsdaten (Puls, Gewicht, Geburtsjahr, Antworten auf die Gesundheitsfragen). Teile sie nur mit Personen und Diensten, denen du vertraust. Der Export bleibt auf dem Gerät, bis du ihn teilst.")
            }
        }
        .scrollContentBackground(.hidden)
        .dsPageBackground()
        .navigationTitle(Text("Daten exportieren"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.bg, for: .navigationBar)
        .onDisappear { model.cancel() }
    }

    @ViewBuilder
    private var actionRows: some View {
        switch model.phase {
        case .idle:
            exportButton
        case .running(let p):
            VStack(alignment: .leading, spacing: DS.Space.s) {
                ProgressView(value: p) {
                    Text("Export wird erstellt …")
                }
                .tint(Theme.link)
                Text(p.formatted(.percent.precision(.fractionLength(0))))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Theme.text2)
            }
            .padding(.vertical, DS.Space.xs)
            Button("Abbrechen", role: .cancel) { model.cancel() }
        case .done(let url, let rides, let bytes):
            let size = DSFormat.bytes(Int64(bytes))
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Label {
                    Text("Export bereit")
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.ok)
                }
                .font(.headline)
                Text("\(rides) Fahrten · \(size)")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Theme.text2)
                Text(url.lastPathComponent)
                    .font(.footnote)
                    .foregroundStyle(Theme.text2)
            }
            .padding(.vertical, DS.Space.xs)
            ShareLink(item: url) {
                Label("Datei teilen oder sichern", systemImage: "square.and.arrow.up")
            }
            .foregroundStyle(Theme.link)
            Button("Neu erstellen") { model.reset() }
                .foregroundStyle(Theme.link)
        case .failed(let message):
            Text("Export fehlgeschlagen: \(message)")
                .foregroundStyle(Theme.bad)
            exportButton
        }
    }

    private var exportButton: some View {
        Button {
            model.start(container: context.container, library: library)
        } label: {
            Label("Alle Daten exportieren", systemImage: "square.and.arrow.up.on.square")
        }
        .foregroundStyle(Theme.link)
    }
}
