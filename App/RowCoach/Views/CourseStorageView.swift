import SwiftUI

/// Einstellungen → Strecken auf dem Gerät: geladene Strecken mit Grösse, einzeln (Wischen oder Knopf) oder alle
/// entfernen, um Speicher frei zu machen (Falk 29.11.2026). Die Standardstrecken gehören zum App-Paket und lassen
/// sich nicht entfernen. Fahrten bleiben erhalten; eine entfernte Strecke lässt sich jederzeit wieder laden.
struct CourseStorageView: View {
    @Environment(CourseDownloads.self) private var downloads
    @Environment(CourseLibrary.self) private var library
    @State private var items: [CourseDownloads.StoredCourse] = []
    @State private var loaded = false
    @State private var pending: CourseDownloads.StoredCourse?
    @State private var confirmAll = false

    private var total: Int64 { items.reduce(0) { $0 + $1.bytes } }

    var body: some View {
        List {
            Section {
                LabeledContent("Geladene Strecken", value: "\(items.count)")
                LabeledContent("Belegt", value: DSFormat.bytes(total))
                if let free = Self.freeSpace {
                    LabeledContent("Frei auf dem Gerät", value: DSFormat.bytes(free))
                }
            } footer: {
                Text("Die \(library.bundledIds.count) Standardstrecken gehören zur App und bleiben immer verfügbar.")
            }

            if loaded && items.isEmpty {
                Section {
                    Text("Keine geladenen Strecken. Strecken lädst du im Tab „Strecken“.")
                        .foregroundStyle(Theme.secondaryText)
                }
            } else if !items.isEmpty {
                Section {
                    ForEach(items) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(title(item.id)).lineLimit(2)
                                Text(DSFormat.bytes(item.bytes)).font(.footnote.monospacedDigit())
                                    .foregroundStyle(Theme.secondaryText)
                            }
                            Spacer()
                            Button { pending = item } label: {
                                Image(systemName: "trash").foregroundStyle(Theme.warn)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(Text("Entfernen"))
                        }
                        .swipeActions {
                            Button(role: .destructive) { pending = item } label: {
                                Label("Entfernen", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text("Vom Server geladen")
                } footer: {
                    Text("Deine Fahrten bleiben erhalten. Entfernte Strecken lassen sich jederzeit wieder laden.")
                }

                Section {
                    Button(role: .destructive) { confirmAll = true } label: {
                        Text("Alle geladenen Strecken entfernen")
                    }
                }
            }
        }
        .navigationTitle(Text("Strecken auf dem Gerät"))
        .task { await refresh() }
        .confirmationDialog(pending.map { String(localized: "„\(title($0.id))“ vom Gerät entfernen?") } ?? "",
                            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible, presenting: pending) { item in
            Button(String(localized: "Entfernen (\(DSFormat.bytes(item.bytes)) frei)"), role: .destructive) {
                Task { await downloads.remove(item.id); await refresh() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Deine Fahrten bleiben erhalten. Die Strecke lässt sich jederzeit wieder laden.")
        }
        .confirmationDialog(String(localized: "Alle geladenen Strecken entfernen?"), isPresented: $confirmAll,
                            titleVisibility: .visible) {
            Button(String(localized: "Alle entfernen (\(DSFormat.bytes(total)) frei)"), role: .destructive) {
                Task { await downloads.removeAll(); await refresh() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die Standardstrecken und deine Fahrten bleiben erhalten.")
        }
    }

    private func refresh() async {
        items = await downloads.storedCourses()
        loaded = true
    }

    private func title(_ id: String) -> String {
        if let c = library.course(id: id) { return c.titleText }
        if let e = library.catalog?.courses.first(where: { $0.id == id }) { return CourseText.localized(e.title) }
        return id
    }

    /// Freier Speicher, wie ihn iOS für wichtige Daten anbietet (inkl. dessen, was das System freiräumen kann)
    private static var freeSpace: Int64? {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let v = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return v?.volumeAvailableCapacityForImportantUsage
    }
}
