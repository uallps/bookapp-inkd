#if Edicion
import SwiftUI
import Observation

/// Original Formato y edición: guarda el formato, la editorial y el idioma de cada libro en
/// `editions.json`; los muestra en la fila, los edita en el detalle y filtra la biblioteca
/// por formato.
@Observable
final class EditionPlugin: DataPlugin, ViewPlugin, LibraryFilterPlugin {
    let name = "Formato y edición"

    /// El filtro elegido en la biblioteca.
    var selectedFilter: EditionFilter = .all

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<BookEdition>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<BookEdition>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "editions.json"), sample: [
            BookEntry(bookID: Book.samplePrinceID,
                      value: BookEdition(format: .paper, publisher: "Salamandra", language: "Español")),
        ])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    // MARK: - Datos

    /// Los datos del ejemplar de un libro (vacíos si no tiene).
    func edition(for bookID: UUID) -> BookEdition {
        data[bookID] ?? BookEdition()
    }

    /// Guarda los datos del ejemplar. Si se quedan vacíos, el libro deja de tener entrada.
    func setEdition(_ edition: BookEdition, for bookID: UUID) {
        data[bookID] = edition.isEmpty ? nil : edition
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showEdition }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: edition(for: book.id).summary)
    }

    func bookDetailView(for book: Book) -> some View {
        EditionSection(edition: Binding(
            get: { self.edition(for: book.id) },
            set: { self.setEdition($0, for: book.id) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar formato y edición", isOn: Binding(
            get: { self.config.showEdition },
            set: { self.config.showEdition = $0 }
        ))
    }

    // MARK: - LibraryFilterPlugin

    func libraryFilterView(for books: [Book]) -> some View {
        EditionFilterSection(selection: Binding(
            get: { self.selectedFilter },
            set: { self.selectedFilter = $0 }
        ))
    }

    func filter(_ books: [Book]) -> [Book] {
        books.filter { selectedFilter.matches(edition(for: $0.id).format) }
    }
}
#endif
