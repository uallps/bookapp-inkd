#if Categorias
import Foundation
import Testing
@testable import inkd

/// F3 Categorías: clasificación de los libros y filtrado de la biblioteca.
/// Solo se compilan con el trait `Categorias` (swift test --traits Categorias).
struct CategoriesTests {
    private let libros = ["A", "B", "C", "D"].map { Book(title: $0) }

    /// Un plugin con dos libros de «Novela» (uno escrito distinto), uno de «ensayo» y uno sin categoría.
    private func makePlugin() async -> CategoriesPlugin {
        let plugin = CategoriesPlugin(config: makeTestConfig(), storage: MockPluginStorage())
        await plugin.load()
        plugin.setCategory("Novela", for: libros[0].id)
        plugin.setCategory("ensayo", for: libros[1].id)
        plugin.setCategory("  novela ", for: libros[2].id)
        return plugin
    }

    // MARK: - Nombres

    @Test func elNombreQuitaEspaciosSobrantes() {
        #expect(CategoryName.clean("  Ciencia ficción  ") == "Ciencia ficción")
    }

    @Test func unaCategoriaVaciaOSoloEspaciosEsSinCategoria() {
        #expect(CategoryName.clean(nil) == nil)
        #expect(CategoryName.clean("") == nil)
        #expect(CategoryName.clean("   ") == nil)
    }

    @Test func seConservaLaPrimeraEscrituraDeUnaCategoriaRepetida() {
        #expect(CategoryName.unique(["Novela", "NOVELA"]) == ["Novela"])
    }

    @Test func lasCategoriasSeListanSinRepetirYOrdenadas() async {
        let plugin = await makePlugin()
        #expect(plugin.categories(in: libros) == ["ensayo", "Novela"])
        #expect(plugin.categories(in: []).isEmpty)
    }

    // MARK: - Filtro

    private func titulos(_ plugin: CategoriesPlugin, _ filtro: CategoryFilter) -> [String] {
        plugin.selectedFilter = filtro
        return plugin.filter(libros).map(\.title)
    }

    @Test func todasNoFiltraNada() async {
        let plugin = await makePlugin()
        #expect(titulos(plugin, .all) == ["A", "B", "C", "D"])
    }

    @Test func filtrarPorCategoriaNoDistingueMayusculasNiEspacios() async {
        let plugin = await makePlugin()
        #expect(titulos(plugin, .category("Novela")) == ["A", "C"])
        #expect(titulos(plugin, .category("ensayo")) == ["B"])
    }

    @Test func filtrarSinCategoriaDejaSoloLosQueNoTienen() async {
        let plugin = await makePlugin()
        #expect(titulos(plugin, .uncategorized) == ["D"])
    }

    @Test func siLaCategoriaElegidaYaNoExisteSeVenTodos() async {
        let plugin = await makePlugin()
        #expect(titulos(plugin, .category("Poesía")) == ["A", "B", "C", "D"])
    }

    @Test func losTitulosDelSelectorSonLegibles() {
        #expect(CategoryFilter.all.title == "Todas")
        #expect(CategoryFilter.uncategorized.title == "Sin categoría")
        #expect(CategoryFilter.category("Novela").title == "Novela")
    }

    // MARK: - Datos

    @Test func vaciarElCampoQuitaLaCategoria() async {
        let plugin = await makePlugin()
        plugin.setCategory("", for: libros[0].id)
        #expect(plugin.categoryName(for: libros[0].id) == nil)
    }

    @Test func alBorrarElLibroSeBorraSuCategoria() async {
        let plugin = await makePlugin()
        plugin.willDeleteBook(libros[1])
        #expect(plugin.categoryName(for: libros[1].id) == nil)
        #expect(plugin.categories(in: libros) == ["Novela"])
    }

    @Test func laCategoriaSeGuardaYSeVuelveALeer() async throws {
        let storage = MockPluginStorage<String>()
        let plugin = CategoriesPlugin(config: makeTestConfig(), storage: storage)
        await plugin.load()
        plugin.setCategory("Ciencia ficción", for: libros[0].id)
        await plugin.lastSave?.value
        let otro = CategoriesPlugin(config: makeTestConfig(), storage: storage)
        await otro.load()
        #expect(otro.categoryName(for: libros[0].id) == "Ciencia ficción")
    }

    // Prueba de integración: ViewModel + registro + plugin, juntos. Solo el almacenamiento es un espía.
    @Test("Al borrar un libro en la biblioteca, el plugin borra su categoría")
    func deletingBookDeletesItsCategory() async {
        let libro = Book(title: "Con datos")
        let plugin = CategoriesPlugin(config: makeTestConfig(), storage: MockPluginStorage())
        await plugin.load()
        plugin.setCategory("Novela", for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.categoryName(for: libro.id) == nil)
    }
}
#endif
