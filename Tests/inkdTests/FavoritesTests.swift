#if Favoritos
import Foundation
import Testing
@testable import inkd

/// Favoritos: marcado de libros, filtro de la biblioteca, persistencia y avisos del
/// registro. Solo se compilan con el trait `Favoritos`.
struct FavoritesTests {
    private let libros = ["A", "B", "C", "D"].map { Book(title: $0) }

    private func makePlugin(config: AppConfig = makeTestConfig()) async -> FavoritesPlugin {
        let plugin = FavoritesPlugin(config: config, storage: MockPluginStorage())
        await plugin.load()
        return plugin
    }

    // MARK: - Marcado

    @Test func unLibroNuevoNoEsFavorito() async {
        let plugin = await makePlugin()
        #expect(plugin.isFavorite(for: libros[0].id) == false)
        #expect(plugin.filter(libros).map(\.title) == ["A", "B", "C", "D"])
    }

    @Test func marcarYDesmarcarSoloAfectaAlLibroIndicado() async {
        let plugin = await makePlugin()

        plugin.setFavorite(true, for: libros[0].id)
        plugin.setFavorite(true, for: libros[2].id)

        #expect(plugin.isFavorite(for: libros[0].id))
        #expect(plugin.isFavorite(for: libros[1].id) == false)
        #expect(plugin.isFavorite(for: libros[2].id))

        plugin.setFavorite(false, for: libros[0].id)
        #expect(plugin.isFavorite(for: libros[0].id) == false)
        #expect(plugin.isFavorite(for: libros[2].id))
    }

    @Test func alternarCambiaElEstadoYEsIdempotenteAlFijarlo() async {
        let plugin = await makePlugin()
        let id = libros[1].id

        plugin.toggleFavorite(for: id)
        #expect(plugin.isFavorite(for: id))
        plugin.toggleFavorite(for: id)
        #expect(plugin.isFavorite(for: id) == false)

        plugin.setFavorite(true, for: id)
        plugin.setFavorite(true, for: id)
        #expect(plugin.isFavorite(for: id))
    }

    // MARK: - Filtro

    @Test func conElFiltroApagadoSeVenTodosYSeConservaElOrden() async {
        let plugin = await makePlugin()
        plugin.setFavorite(true, for: libros[1].id)
        plugin.setFavorite(true, for: libros[3].id)

        #expect(plugin.filter(libros).map(\.title) == ["A", "B", "C", "D"])
    }

    @Test func conSoloFavoritosSeVenLosMarcadosYSeConservaElOrden() async {
        let plugin = await makePlugin()
        plugin.setFavorite(true, for: libros[3].id)
        plugin.setFavorite(true, for: libros[1].id)
        plugin.onlyFavorites = true

        #expect(plugin.filter(libros).map(\.title) == ["B", "D"])
    }

    @Test func sinFavoritosElFiltroDevuelveUnaListaVacia() async {
        let plugin = await makePlugin()
        plugin.onlyFavorites = true

        #expect(plugin.filter(libros).isEmpty)
    }

    @Test func desmarcarConElFiltroActivoQuitaElLibroDeLaLista() async {
        let plugin = await makePlugin()
        plugin.onlyFavorites = true
        plugin.toggleFavorite(for: libros[2].id)
        #expect(plugin.filter(libros).map(\.title) == ["C"])

        plugin.toggleFavorite(for: libros[2].id)
        #expect(plugin.filter(libros).isEmpty)
    }

    // MARK: - Persistencia y borrado

    @Test func losFavoritosSeGuardanYSeVuelvenALeer() async {
        let storage = MockPluginStorage<Bool>()
        let plugin = FavoritesPlugin(config: makeTestConfig(), storage: storage)
        await plugin.load()
        plugin.setFavorite(true, for: libros[0].id)
        plugin.setFavorite(true, for: libros[2].id)
        await plugin.lastSave?.value

        let otro = FavoritesPlugin(config: makeTestConfig(), storage: storage)
        await otro.load()

        #expect(otro.isFavorite(for: libros[0].id))
        #expect(otro.isFavorite(for: libros[1].id) == false)
        #expect(otro.isFavorite(for: libros[2].id))
    }

    @Test func alBorrarElLibroSeBorraSuFavorito() async {
        let plugin = await makePlugin()
        plugin.setFavorite(true, for: libros[1].id)

        plugin.willDeleteBook(libros[1])

        #expect(plugin.isFavorite(for: libros[1].id) == false)
    }

    @Test("Al borrar un libro en la biblioteca, el plugin borra su favorito")
    func deletingBookDeletesItsFavorite() async {
        let libro = Book(title: "Con datos")
        let plugin = await makePlugin()
        plugin.setFavorite(true, for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.isFavorite(for: libro.id) == false)
    }

    // MARK: - Ajuste y combinación con otros filtros

    @Test func elAjusteDesactivaLasVistasYElFiltroPeroConservaLosDatos() async {
        let config = makeTestConfig()
        let plugin = FavoritesPlugin(config: config, storage: MockPluginStorage())
        await plugin.load()
        plugin.setFavorite(true, for: libros[0].id)
        plugin.onlyFavorites = true
        let registry = PluginRegistry()
        registry.register(plugin)

        config.showFavorites = false

        #expect(plugin.isEnabled == false)
        #expect(registry.visibleBooks(libros).map(\.title) == ["A", "B", "C", "D"])
        #expect(registry.bookRowViews(for: libros[0]).isEmpty)
        #expect(registry.bookDetailViews(for: libros[0]).isEmpty)
        #expect(registry.libraryFilterViews(for: libros).isEmpty)
        #expect(registry.settingsViews().count == 1)

        config.showFavorites = true
        #expect(registry.visibleBooks(libros).map(\.title) == ["A"])
        #expect(plugin.isFavorite(for: libros[0].id))
    }

#if Categorias
    @Test func seCombinaConElFiltroDeCategorias() async {
        let config = makeTestConfig()
        let favorites = FavoritesPlugin(config: config, storage: MockPluginStorage())
        let categories = CategoriesPlugin(config: config, storage: MockPluginStorage())
        await favorites.load()
        await categories.load()

        favorites.setFavorite(true, for: libros[0].id)
        favorites.setFavorite(true, for: libros[1].id)
        categories.setCategory("Novela", for: libros[1].id)
        categories.setCategory("Novela", for: libros[2].id)
        favorites.onlyFavorites = true
        categories.selectedFilter = .category("Novela")

        let registry = PluginRegistry()
        registry.register(favorites)
        registry.register(categories)

        #expect(registry.visibleBooks(libros).map(\.title) == ["B"])

        favorites.onlyFavorites = false
        #expect(registry.visibleBooks(libros).map(\.title) == ["B", "C"])
    }
#endif

#if Estadisticas
    @Test func filtrarFavoritosNoAlteraLasEstadisticasDeTodaLaBiblioteca() async {
        let config = makeTestConfig()
        let favorites = FavoritesPlugin(config: config, storage: MockPluginStorage())
        let statistics = StatisticsPlugin(config: config)
        await favorites.load()
        favorites.setFavorite(true, for: libros[0].id)
        favorites.onlyFavorites = true

        #expect(favorites.filter(libros).count == 1)
        #expect(statistics.statistics(for: libros).total == 4)
    }
#endif
}
#endif
