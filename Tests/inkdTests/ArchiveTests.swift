#if Archivados
import Foundation
import Testing
@testable import inkd

/// Archivados: archivado independiente del estado de lectura, filtro de la biblioteca,
/// consulta de archivados, persistencia y avisos del registro.
/// Solo se compila con el trait `Archivados`.
struct ArchiveTests {
    private let libros = ["A", "B", "C", "D"].map { Book(title: $0) }

    private func makePlugin(config: AppConfig? = nil) async -> ArchivePlugin {
        let config = config ?? makeTestConfig()
        let plugin = ArchivePlugin(config: config, storage: MockPluginStorage())
        await plugin.load()
        return plugin
    }

    // MARK: - Archivado

    @Test func unLibroNuevoNoEstaArchivado() async {
        let plugin = await makePlugin()

        #expect(plugin.isArchived(for: libros[0].id) == false)
        #expect(plugin.archivedBooks(in: libros).isEmpty)
        #expect(plugin.filter(libros).map(\.title) == ["A", "B", "C", "D"])
    }

    @Test func archivarYDesarchivarSoloAfectaAlLibroIndicado() async {
        let plugin = await makePlugin()

        plugin.archive(for: libros[0].id)
        plugin.archive(for: libros[2].id)

        #expect(plugin.isArchived(for: libros[0].id))
        #expect(plugin.isArchived(for: libros[1].id) == false)
        #expect(plugin.isArchived(for: libros[2].id))

        plugin.unarchive(for: libros[0].id)
        #expect(plugin.isArchived(for: libros[0].id) == false)
        #expect(plugin.isArchived(for: libros[2].id))
    }

    @Test func archivarYDesarchivarSonIdempotentes() async {
        let plugin = await makePlugin()
        let id = libros[1].id

        plugin.archive(for: id)
        plugin.archive(for: id)
        #expect(plugin.archivedBooks(in: libros).map(\.title) == ["B"])

        plugin.unarchive(for: id)
        plugin.unarchive(for: id)
        #expect(plugin.isArchived(for: id) == false)
    }

    @Test func conservaElOrdenAlConsultarYFiltrar() async {
        let plugin = await makePlugin()
        plugin.archive(for: libros[3].id)
        plugin.archive(for: libros[1].id)

        #expect(plugin.archivedBooks(in: libros).map(\.title) == ["B", "D"])
        #expect(plugin.filter(libros).map(\.title) == ["A", "C"])
    }

    @Test(arguments: [ReadingStatus.toRead, .reading, .read])
    func archivarNoCambiaElEstadoNiLosDatos(status: ReadingStatus) async {
        let libro = Book(title: "Con estado", author: "Autora", status: status)
        let plugin = await makePlugin()

        plugin.archive(for: libro.id)
        #expect(plugin.isArchived(for: libro.id))
        #expect(libro.status == status)
        #expect(libro.title == "Con estado")
        #expect(libro.author == "Autora")

        plugin.unarchive(for: libro.id)
        #expect(plugin.isArchived(for: libro.id) == false)
        #expect(libro.status == status)
        #expect(libro.title == "Con estado")
        #expect(libro.author == "Autora")
    }

    // MARK: - Persistencia y borrado

    @Test func losArchivadosSeGuardanYSeVuelvenALeer() async {
        let storage = MockPluginStorage<Bool>()
        let plugin = ArchivePlugin(config: makeTestConfig(), storage: storage)
        await plugin.load()
        plugin.archive(for: libros[0].id)
        plugin.archive(for: libros[2].id)
        await plugin.lastSave?.value

        let otro = ArchivePlugin(config: makeTestConfig(), storage: storage)
        await otro.load()

        #expect(otro.isArchived(for: libros[0].id))
        #expect(otro.isArchived(for: libros[1].id) == false)
        #expect(otro.isArchived(for: libros[2].id))
    }

    @Test func archiveJSONConservaElEstadoEntreEjecuciones() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storage = JSONPluginStorage<Bool>(filename: "archive.json", directory: directory)

        let plugin = ArchivePlugin(config: makeTestConfig(), storage: storage)
        await plugin.load()
        plugin.archive(for: libros[1].id)
        await plugin.lastSave?.value

        let reopened = ArchivePlugin(config: makeTestConfig(), storage: storage)
        await reopened.load()

        #expect(reopened.archivedBooks(in: libros).map(\.title) == ["B"])
        #expect(FileManager.default.fileExists(
            atPath: directory.appendingPathComponent("archive.json").path))
    }

    @Test func alBorrarElLibroSeBorraSuEntradaDeArchivo() async {
        let plugin = await makePlugin()
        plugin.archive(for: libros[1].id)

        plugin.willDeleteBook(libros[1])

        #expect(plugin.isArchived(for: libros[1].id) == false)
    }

    @Test("Al borrar un libro en la biblioteca, el plugin borra su marca de archivo")
    func deletingBookDeletesItsArchiveEntry() async {
        let libro = Book(title: "Con datos")
        let plugin = await makePlugin()
        plugin.archive(for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.isArchived(for: libro.id) == false)
        #expect(viewModel.books.isEmpty)
    }

    // MARK: - Ajuste y combinación con otros filtros

    @Test func elAjusteDesactivaLasVistasYElFiltroPeroConservaLosArchivados() async {
        let config = makeTestConfig()
        let plugin = ArchivePlugin(config: config, storage: MockPluginStorage())
        await plugin.load()
        plugin.archive(for: libros[0].id)
        let registry = PluginRegistry()
        registry.register(plugin)

        #expect(registry.visibleBooks(libros).map(\.title) == ["B", "C", "D"])

        config.showArchive = false

        #expect(plugin.isEnabled == false)
        #expect(registry.visibleBooks(libros).map(\.title) == ["A", "B", "C", "D"])
        #expect(registry.bookRowViews(for: libros[0]).isEmpty)
        #expect(registry.bookDetailViews(for: libros[0]).isEmpty)
        #expect(registry.libraryFilterViews(for: libros).isEmpty)
        #expect(registry.settingsViews().count == 1)

        config.showArchive = true
        #expect(registry.visibleBooks(libros).map(\.title) == ["B", "C", "D"])
        #expect(plugin.isArchived(for: libros[0].id))
    }

#if Categorias
    @Test func archivarNoBorraLaCategoria() async {
        let config = makeTestConfig()
        let archive = ArchivePlugin(config: config, storage: MockPluginStorage())
        let categories = CategoriesPlugin(config: config, storage: MockPluginStorage())
        await archive.load()
        await categories.load()
        categories.setCategory("Novela", for: libros[0].id)

        archive.archive(for: libros[0].id)
        archive.unarchive(for: libros[0].id)

        #expect(categories.categoryName(for: libros[0].id) == "Novela")
    }
#endif

#if Favoritos
    @Test func archivarNoBorraElFavorito() async {
        let config = makeTestConfig()
        let archive = ArchivePlugin(config: config, storage: MockPluginStorage())
        let favorites = FavoritesPlugin(config: config, storage: MockPluginStorage())
        await archive.load()
        await favorites.load()
        favorites.setFavorite(true, for: libros[0].id)

        archive.archive(for: libros[0].id)
        archive.unarchive(for: libros[0].id)

        #expect(favorites.isFavorite(for: libros[0].id))
    }
#endif

#if Categorias && Favoritos
    @Test func unArchivadoNoReaparecePorCoincidirConCategoriasYFavoritos() async {
        let config = makeTestConfig()
        let archive = ArchivePlugin(config: config, storage: MockPluginStorage())
        let categories = CategoriesPlugin(config: config, storage: MockPluginStorage())
        let favorites = FavoritesPlugin(config: config, storage: MockPluginStorage())
        await archive.load()
        await categories.load()
        await favorites.load()

        for book in libros.prefix(2) {
            categories.setCategory("Novela", for: book.id)
            favorites.setFavorite(true, for: book.id)
        }
        archive.archive(for: libros[0].id)
        categories.selectedFilter = .category("Novela")
        favorites.onlyFavorites = true

        let registry = PluginRegistry()
        registry.register(categories)
        registry.register(favorites)
        registry.register(archive)

        #expect(registry.visibleBooks(libros).map(\.title) == ["B"])

        archive.unarchive(for: libros[0].id)
        #expect(registry.visibleBooks(libros).map(\.title) == ["A", "B"])
        #expect(categories.categoryName(for: libros[0].id) == "Novela")
        #expect(favorites.isFavorite(for: libros[0].id))
    }
#endif

#if Abandonados
    @Test func archivarNoBorraElAbandonoNiCambiaElEstado() async {
        let config = makeTestConfig()
        let archive = ArchivePlugin(config: config, storage: MockPluginStorage())
        let abandoned = AbandonedPlugin(config: config, storage: MockPluginStorage())
        await archive.load()
        await abandoned.load()
        let abandono = Abandonment.make(page: "42", reason: "Sin tiempo")
        abandoned.setAbandonment(abandono, for: libros[0].id)

        archive.archive(for: libros[0].id)
        archive.unarchive(for: libros[0].id)

        #expect(abandoned.abandonment(for: libros[0].id)?.page == 42)
        #expect(abandoned.abandonment(for: libros[0].id)?.reason == "Sin tiempo")
        #expect(libros[0].status == .toRead)
    }
#endif

#if Estadisticas
    @Test func lasEstadisticasSiguenContandoLosArchivados() async {
        let config = makeTestConfig()
        let archive = ArchivePlugin(config: config, storage: MockPluginStorage())
        let statistics = StatisticsPlugin(config: config)
        await archive.load()
        archive.archive(for: libros[0].id)

        #expect(archive.filter(libros).count == 3)
        #expect(statistics.statistics(for: libros).total == 4)
    }
#endif

#if Exportar
    @Test func laExportacionSigueIncluyendoLosArchivados() async {
        let config = makeTestConfig()
        let archive = ArchivePlugin(config: config, storage: MockPluginStorage())
        await archive.load()
        archive.archive(for: libros[0].id)

        let texto = ExportFormat.markdown.text(for: libros)

        #expect(archive.filter(libros).count == 3)
        #expect(texto.contains("| A |"))
    }
#endif
}
#endif
