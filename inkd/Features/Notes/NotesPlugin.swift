#if Notas
import SwiftUI
import Observation

/// F2 Notas y citas: guarda las anotaciones en `notes.json`; aporta el resumen de la fila,
/// la sección del detalle y su ajuste.
@Observable
final class NotesPlugin: DataPlugin, ViewPlugin {
    let name = "Notas y citas"

    /// Lo que se está escribiendo en la sección de cada libro (no se guarda en disco).
    private var drafts: [UUID: NotesDraft] = [:]

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<[Note]>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<[Note]>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "notes.json"), sample: [
            BookEntry(bookID: Book.sampleSolitudeID, value: [Note(
                text: "Muchos años después, frente al pelotón de fusilamiento…",
                kind: .quote, page: 1, createdAt: Date(timeIntervalSince1970: 1_760_000_000))]),
        ])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    /// Las notas de un libro.
    func notes(for bookID: UUID) -> [Note] {
        data[bookID] ?? []
    }

    func setNotes(_ notes: [Note], for bookID: UUID) {
        data[bookID] = notes.isEmpty ? nil : notes
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
        drafts[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showNotes }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: notes(for: book.id).notesSummary)
    }

    func bookDetailView(for book: Book) -> some View {
        NotesSection(
            notes: Binding(
                get: { self.notes(for: book.id) },
                set: { self.setNotes($0, for: book.id) }
            ),
            draft: Binding(
                get: { self.drafts[book.id] ?? NotesDraft() },
                set: { self.drafts[book.id] = $0 }
            ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar notas y citas", isOn: Binding(
            get: { self.config.showNotes },
            set: { self.config.showNotes = $0 }
        ))
    }
}
#endif
