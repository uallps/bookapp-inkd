#if Progreso
import SwiftUI
import Observation

/// F1 Progreso: guarda el total de páginas y la página actual de cada libro en
/// `progress.json`; aporta el resumen de la fila, la sección del detalle y su ajuste.
/// El núcleo no lo conoce: solo la app lo crea y lo registra.
@Observable
final class ProgressPlugin: DataPlugin, ViewPlugin {
    let name = "Progreso"

    /// Lo que se está escribiendo en la sección de cada libro (no se guarda en disco).
    private var drafts: [UUID: ProgressDraft] = [:]

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<BookProgress>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<BookProgress>)? = nil) {
        self.config = config
        // Datos de ejemplo para los libros de muestra: se quedan si aún no hay fichero.
        data = PluginData(
            storage: storage ?? JSONPluginStorage(filename: "progress.json"),
            sample: [
                BookEntry(bookID: Book.sampleSolitudeID, value: BookProgress(totalPages: 471, currentPage: 471)),
                BookEntry(bookID: Book.sampleWindID, value: BookProgress(totalPages: 880, currentPage: 312)),
            ])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    /// El progreso de un libro, si tiene algo apuntado.
    func progress(for bookID: UUID) -> BookProgress? {
        data[bookID]
    }

    /// Guarda el progreso de un libro con las reglas de `BookProgress.normalized()`.
    /// Si queda vacío (sin total y en la página 0) se quita su entrada.
    func setProgress(_ progress: BookProgress, for bookID: UUID) {
        let progress = progress.normalized()
        let newValue: BookProgress? = progress.isEmpty ? nil : progress
        guard newValue != data[bookID] else { return }  // sin cambios: no se guarda
        data[bookID] = newValue
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
        drafts[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showProgress }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: progress(for: book.id)?.summary)
    }

    func bookDetailView(for book: Book) -> some View {
        ProgressSection(
            progress: Binding(
                get: { self.progress(for: book.id) ?? BookProgress() },
                set: { self.setProgress($0, for: book.id) }
            ),
            draft: Binding(
                get: { self.drafts[book.id] ?? ProgressDraft() },
                set: { self.drafts[book.id] = $0 }
            ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar progreso de lectura", isOn: Binding(
            get: { self.config.showProgress },
            set: { self.config.showProgress = $0 }
        ))
    }
}
#endif
