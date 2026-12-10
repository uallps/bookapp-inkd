#if Favoritos
import SwiftUI
import Observation

/// Favoritos (característica opcional, no CORE): guarda qué libros son favoritos en
/// `favorites.json`; aporta su botón a la fila, su sección al detalle, el filtro de la
/// biblioteca y su ajuste.
@Observable
final class FavoritesPlugin: DataPlugin, ViewPlugin, LibraryFilterPlugin {
    let name = "Favoritos"

    /// Si la biblioteca muestra solo los libros favoritos.
    var onlyFavorites = false

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<Bool>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<Bool>)? = nil) {
        self.config = config
        data = PluginData(
            storage: storage ?? JSONPluginStorage(filename: "favorites.json"),
            sample: [BookEntry(bookID: Book.sampleWindID, value: true)])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    // MARK: - Datos

    func isFavorite(for bookID: UUID) -> Bool {
        data[bookID] == true
    }

    /// Marca o desmarca un libro. Al desmarcarlo se borra su entrada del fichero.
    func setFavorite(_ favorite: Bool, for bookID: UUID) {
        guard isFavorite(for: bookID) != favorite else { return }
        data[bookID] = favorite ? true : nil
    }

    func toggleFavorite(for bookID: UUID) {
        setFavorite(!isFavorite(for: bookID), for: bookID)
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showFavorites }

    func bookRowView(for book: Book) -> some View {
        FavoriteRowView(isFavorite: isFavorite(for: book.id)) {
            self.toggleFavorite(for: book.id)
        }
    }

    func bookDetailView(for book: Book) -> some View {
        FavoriteSection(isFavorite: Binding(
            get: { self.isFavorite(for: book.id) },
            set: { self.setFavorite($0, for: book.id) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar favoritos", isOn: Binding(
            get: { self.config.showFavorites },
            set: { self.config.showFavorites = $0 }
        ))
    }

    // MARK: - LibraryFilterPlugin

    func libraryFilterView(for books: [Book]) -> some View {
        FavoriteFilterSection(onlyFavorites: Binding(
            get: { self.onlyFavorites },
            set: { self.onlyFavorites = $0 }
        ))
    }

    func filter(_ books: [Book]) -> [Book] {
        onlyFavorites ? books.filter { isFavorite(for: $0.id) } : books
    }
}
#endif
