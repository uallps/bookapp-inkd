#if Categorias
import SwiftUI
import Observation

/// F3 Categorías: guarda la categoría de cada libro en `categories.json`; aporta la
/// categoría a la fila, su sección al detalle, el filtro de la biblioteca y su ajuste.
@Observable
final class CategoriesPlugin: DataPlugin, ViewPlugin, LibraryFilterPlugin {
    let name = "Categorías"

    /// El filtro elegido en la biblioteca.
    var selectedFilter: CategoryFilter = .all

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<String>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<String>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "categories.json"), sample: [BookEntry(bookID: Book.sampleWindID, value: "Fantasía")])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    // MARK: - Datos

    /// La categoría de un libro para mostrar y comparar, o `nil` si no tiene.
    func categoryName(for bookID: UUID) -> String? {
        CategoryName.clean(data[bookID])
    }

    /// Lo escrito en el campo de categoría. Vaciarlo quita la categoría.
    func setCategory(_ text: String, for bookID: UUID) {
        data[bookID] = text.isEmpty ? nil : text
    }

    /// Las categorías que hay en esos libros.
    func categories(in books: [Book]) -> [String] {
        CategoryName.unique(books.compactMap { categoryName(for: $0.id) })
    }

    /// Las opciones del filtro: Todas, Sin categoría y cada categoría que hay.
    func filterOptions(for books: [Book]) -> [CategoryFilter] {
        [.all, .uncategorized] + categories(in: books).map { .category($0) }
    }

    /// El filtro elegido, o «Todas» si su categoría ya no existe (por ejemplo,
    /// tras borrar el último libro que la tenía).
    private func activeFilter(for books: [Book]) -> CategoryFilter {
        filterOptions(for: books).contains(selectedFilter) ? selectedFilter : .all
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showCategories }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: categoryName(for: book.id))
    }

    func bookDetailView(for book: Book) -> some View {
        CategorySection(category: Binding(
            get: { self.data[book.id] ?? "" },
            set: { self.setCategory($0, for: book.id) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar categorías", isOn: Binding(
            get: { self.config.showCategories },
            set: { self.config.showCategories = $0 }
        ))
    }

    // MARK: - LibraryFilterPlugin

    func libraryFilterView(for books: [Book]) -> some View {
        CategoryFilterSection(
            options: filterOptions(for: books),
            selection: Binding(
                get: { self.selectedFilter },
                set: { self.selectedFilter = $0 }
            ))
    }

    func filter(_ books: [Book]) -> [Book] {
        let active = activeFilter(for: books)
        return books.filter { active.matches(categoryName(for: $0.id)) }
    }
}
#endif
