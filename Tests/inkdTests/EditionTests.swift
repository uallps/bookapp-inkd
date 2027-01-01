#if Edicion
import Foundation
import Testing
@testable import inkd

/// Original Formato y edición: resumen de los datos del ejemplar, filtro por formato, el plugin
/// con su almacenamiento propio, su ajuste y su integración con el registro.
/// Solo se compilan con el trait `Edicion` (swift test --traits Edicion).
@Suite("Característica: Formato y edición")
struct EditionTests {
    private let libros = ["Papel", "Ebook", "Audio", "Sin formato"].map { Book(title: $0) }

    /// Un plugin con un libro de cada formato y uno solo con editorial.
    private func makePlugin(config: AppConfig = makeTestConfig(),
                            storage: MockPluginStorage<BookEdition> = MockPluginStorage()) async -> EditionPlugin {
        let plugin = EditionPlugin(config: config, storage: storage)
        await plugin.load()
        plugin.setEdition(BookEdition(format: .paper), for: libros[0].id)
        plugin.setEdition(BookEdition(format: .ebook), for: libros[1].id)
        plugin.setEdition(BookEdition(format: .audiobook), for: libros[2].id)
        plugin.setEdition(BookEdition(publisher: "Anagrama"), for: libros[3].id)
        return plugin
    }

    // MARK: - Modelo

    @Test func elResumenJuntaFormatoEditorialEIdioma() {
        let edicion = BookEdition(format: .audiobook, publisher: "Minotauro", language: "Español")
        #expect(edicion.summary == "Audiolibro · Minotauro · Español")
    }

    @Test func elResumenSoloLlevaLoIndicadoYSinEspaciosSobrantes() {
        #expect(BookEdition(publisher: "  Anagrama ").summary == "Anagrama")
        #expect(BookEdition(format: .ebook, language: "Inglés").summary == "Ebook · Inglés")
    }

    @Test func sinDatosOSoloEspaciosEstaVacia() {
        #expect(BookEdition().summary == nil)
        #expect(BookEdition().isEmpty)
        #expect(BookEdition(publisher: "   ", language: "").isEmpty)
        #expect(BookEdition(format: .paper).isEmpty == false)
    }

    @Test func seGuardaYSeLeeEnJSON() throws {
        let ediciones = [BookEdition(format: .ebook, publisher: "Salamandra", language: "Español"),
                         BookEdition(publisher: "Anagrama")]
        let datos = try JSONEncoder().encode(ediciones)
        #expect(try JSONDecoder().decode([BookEdition].self, from: datos) == ediciones)
    }

    // MARK: - Filtro

    private func titulos(_ plugin: EditionPlugin, _ filtro: EditionFilter) -> [String] {
        plugin.selectedFilter = filtro
        return plugin.filter(libros).map(\.title)
    }

    @Test func lasOpcionesSonTodosYCadaFormato() {
        #expect(EditionFilter.options == [.all, .format(.paper), .format(.ebook), .format(.audiobook)])
        #expect(EditionFilter.options.map(\.title) == ["Todos", "Papel", "Ebook", "Audiolibro"])
    }

    @Test func todosNoFiltraNada() async {
        let plugin = await makePlugin()
        #expect(titulos(plugin, .all) == ["Papel", "Ebook", "Audio", "Sin formato"])
    }

    @Test func filtrarPorFormatoDejaSoloLosDeEseFormato() async {
        let plugin = await makePlugin()
        #expect(titulos(plugin, .format(.ebook)) == ["Ebook"])
        #expect(titulos(plugin, .format(.audiobook)) == ["Audio"])
    }

    // MARK: - Datos

    @Test func losDatosSeGuardanYSeVuelvenALeer() async {
        let storage = MockPluginStorage<BookEdition>()
        let plugin = EditionPlugin(config: makeTestConfig(), storage: storage)
        await plugin.load()
        let edicion = BookEdition(format: .paper, publisher: "Salamandra", language: "Español")
        plugin.setEdition(edicion, for: libros[0].id)
        await plugin.lastSave?.value

        let otro = EditionPlugin(config: makeTestConfig(), storage: storage)
        await otro.load()

        #expect(otro.edition(for: libros[0].id) == edicion)
    }

    @Test func sinFicheroSeQuedanLosDatosDeEjemplo() async {
        let plugin = EditionPlugin(config: makeTestConfig(), storage: FailingPluginStorage())

        await plugin.load()

        #expect(plugin.edition(for: Book.samplePrinceID).summary == "Papel · Salamandra · Español")
    }

    @Test func losTextosSeGuardanTalComoSeEscriben() async {
        let plugin = await makePlugin()

        plugin.setEdition(BookEdition(publisher: "La "), for: libros[0].id)

        #expect(plugin.edition(for: libros[0].id).publisher == "La ")
    }

    @Test func vaciarLosDatosQuitaLaEntrada() async {
        let storage = MockPluginStorage<BookEdition>()
        let plugin = await makePlugin(storage: storage)

        plugin.setEdition(BookEdition(), for: libros[3].id)
        await plugin.lastSave?.value

        let otro = EditionPlugin(config: makeTestConfig(), storage: storage)
        await otro.load()

        #expect(otro.edition(for: libros[3].id).isEmpty)
        #expect(otro.edition(for: libros[0].id).format == .paper)
    }

    @Test func alBorrarElLibroSeBorranSusDatos() async {
        let plugin = await makePlugin()

        plugin.willDeleteBook(libros[1])

        #expect(plugin.edition(for: libros[1].id).isEmpty)
        #expect(titulos(plugin, .format(.ebook)).isEmpty)
    }

    // MARK: - Ajuste (feature flag en ejecución)

    @Test("Encendido por defecto, aporta fila, detalle y filtro")
    func encendidoPorDefecto() async {
        let plugin = await makePlugin()
        let registry = PluginRegistry()
        registry.register(plugin)

        #expect(plugin.isEnabled)
        #expect(registry.bookRowViews(for: libros[0]).count == 1)
        #expect(registry.bookDetailViews(for: libros[0]).count == 1)
        #expect(registry.libraryFilterViews(for: libros).count == 1)
    }

    @Test("Apagado no aporta vistas ni filtra, pero su ajuste sigue en Ajustes")
    func apagadoNoAportaVistasNiFiltra() async {
        let config = makeTestConfig()
        let plugin = await makePlugin(config: config)
        let registry = PluginRegistry()
        registry.register(plugin)
        plugin.selectedFilter = .format(.ebook)

        config.showEdition = false

        #expect(plugin.isEnabled == false)
        #expect(registry.bookRowViews(for: libros[0]).isEmpty)
        #expect(registry.bookDetailViews(for: libros[0]).isEmpty)
        #expect(registry.libraryFilterViews(for: libros).isEmpty)
        #expect(registry.visibleBooks(libros).map(\.title) == ["Papel", "Ebook", "Audio", "Sin formato"])
        #expect(registry.settingsViews().count == 1)
    }

    @Test("Al reactivarlo los datos siguen ahí")
    func alReactivarloSeConservanLosDatos() async {
        let config = makeTestConfig()
        let plugin = await makePlugin(config: config)

        config.showEdition = false
        config.showEdition = true

        #expect(plugin.edition(for: libros[2].id).format == .audiobook)
    }

    // MARK: - Integración con el ViewModel y el registro

    /// El ViewModel no conoce el plugin: avisa al registro y el plugin borra sus datos.
    @Test("Al borrar un libro en la biblioteca, el plugin borra sus datos")
    func borrarElLibroEnLaBibliotecaBorraSusDatos() async {
        let libro = Book(title: "Con datos")
        let plugin = EditionPlugin(config: makeTestConfig(), storage: MockPluginStorage())
        await plugin.load()
        plugin.setEdition(BookEdition(format: .ebook), for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.edition(for: libro.id).isEmpty)
    }
}
#endif
