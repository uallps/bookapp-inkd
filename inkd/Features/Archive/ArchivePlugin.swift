#if Archivados
import SwiftUI
import Observation

/// Característica opcional Archivados: guarda en `archive.json` qué libros están archivados.
/// Archivar solo los oculta de la biblioteca principal: ni se borran ni cambia su estado
/// de lectura. Aporta la acción al detalle, el acceso a su pantalla y su ajuste.
@Observable
final class ArchivePlugin: DataPlugin, ViewPlugin, LibraryFilterPlugin {
    let name = "Archivados"

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<Bool>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<Bool>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "archive.json"))
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    // MARK: - Datos

    func isArchived(for bookID: UUID) -> Bool {
        data[bookID] == true
    }

    /// Archiva o desarchiva un libro. Al desarchivarlo se borra su entrada del fichero.
    func setArchived(_ archived: Bool, for bookID: UUID) {
        guard isArchived(for: bookID) != archived else { return }
        data[bookID] = archived ? true : nil
    }

    func archive(for bookID: UUID) {
        setArchived(true, for: bookID)
    }

    func unarchive(for bookID: UUID) {
        setArchived(false, for: bookID)
    }

    /// Los libros archivados, en el mismo orden que la biblioteca.
    func archivedBooks(in books: [Book]) -> [Book] {
        books.filter { isArchived(for: $0.id) }
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showArchive }

    func bookRowView(for book: Book) -> some View {
        EmptyView()
    }

    func bookDetailView(for book: Book) -> some View {
        ArchiveSection(isArchived: Binding(
            get: { self.isArchived(for: book.id) },
            set: { self.setArchived($0, for: book.id) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar archivados", isOn: Binding(
            get: { self.config.showArchive },
            set: { self.config.showArchive = $0 }
        ))
    }

    // MARK: - LibraryFilterPlugin

    func libraryFilterView(for books: [Book]) -> some View {
        Section {
            NavigationLink("Archivados") {
                ArchivedBooksView(
                    // Se consulta al abrir y al cambiar los datos: así desarchivar
                    // actualiza la pantalla sin depender de una copia congelada.
                    books: { self.archivedBooks(in: books) },
                    unarchive: { self.unarchive(for: $0) })
            }
        }
    }

    func filter(_ books: [Book]) -> [Book] {
        books.filter { !isArchived(for: $0.id) }
    }
}
#endif
