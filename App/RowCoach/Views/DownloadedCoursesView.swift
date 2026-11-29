import SwiftUI
import RowCoachKit

/// Einstellungen → Geladene Strecken: vom Server geladene Strecken mit Grösse, einzeln oder alle entfernen.
/// Standardstrecken (im App-Paket) erscheinen nicht, sie lassen sich nicht entfernen. Fahrten bleiben erhalten.
struct DownloadedCoursesView: View {
    @Environment(CourseLibrary.self) private var library
    @Environment(CourseDownloads.self) private var downloads
    @State private var pendingRemoval: Course?
    @State private var confirmRemoveAll = false

    private var downloaded: [Course] {
        library.courses.filter { library.installedSizes[$0.id] != nil && !library.bundledIds.contains($0.id) }
    }

    private var total: Int64 { library.installedSizes.values.reduce(0, +) }

    var body: some View {
        Form {
            if downloaded.isEmpty {
                Section {
                    Text("Noch keine Strecke geladen. Weitere Strecken findest du in der Streckenauswahl; sie lassen sich dort mit einem Tipp laden.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    ForEach(downloaded) { c in
                        HStack(alignment: .firstTextBaseline) {
                            Text(c.titleText)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 12)
                            Text(DSFormat.bytes(library.installedSizes[c.id] ?? 0))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .swipeActions {
                            Button(role: .destructive) { pendingRemoval = c } label: {
                                Label("Entfernen", systemImage: "trash")
                            }
                        }
                        .contextMenu {
                            Button(role: .destructive) { pendingRemoval = c } label: {
                                Label("Vom Gerät entfernen", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text(downloaded.count == 1 ? String(localized: "1 Strecke · \(DSFormat.bytes(total))")
                         : String(localized: "\(downloaded.count) Strecken · \(DSFormat.bytes(total))"))
                } footer: {
                    Text("Nach links wischen zum Entfernen. Deine Fahrten bleiben erhalten, und jede Strecke lässt sich jederzeit wieder laden. Die Standardstrecken gehören zur App und erscheinen hier nicht.")
                }
                Section {
                    Button(role: .destructive) { confirmRemoveAll = true } label: {
                        Label("Alle geladenen Strecken entfernen", systemImage: "trash")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .dsPageBackground()
        .navigationTitle(Text("Geladene Strecken"))
        .navigationBarTitleDisplayMode(.inline)
        // .alert statt confirmationDialog: auf dem iPad sonst Popover ohne Abbrechen-Knopf
        .alert(pendingRemoval.map { String(localized: "„\($0.titleText)“ vom Gerät entfernen?") } ?? "",
               isPresented: Binding(get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }),
               presenting: pendingRemoval) { course in
            Button(String(localized: "Entfernen"), role: .destructive) {
                Task { await downloads.remove(course.id) }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Deine Fahrten bleiben erhalten. Die Strecke lässt sich jederzeit wieder laden.")
        }
        .alert(String(localized: "Alle geladenen Strecken entfernen?"), isPresented: $confirmRemoveAll) {
            Button(String(localized: "Alle entfernen"), role: .destructive) {
                let ids = downloaded.map(\.id)
                Task { for id in ids { await downloads.remove(id) } }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Gibt \(DSFormat.bytes(total)) frei. Deine Fahrten bleiben erhalten.")
        }
    }
}
