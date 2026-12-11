#if Progreso
import Foundation
import Testing
@testable import inkd

/// F1 Progreso: porcentaje, reglas de las páginas, resumen de la fila, lectura de los campos
/// el plugin con su almacenamiento propio y su integración con el registro.
/// Solo se compilan con el trait `Progreso` (swift test --traits Progreso).
struct ProgressTests {
    private let libro = UUID()

    // MARK: - Porcentaje

    @Test func porcentajeConTotalValido() {
        let progreso = BookProgress(totalPages: 300, currentPage: 120)
        #expect(progreso.percentage == 40)
    }

    @Test func porcentajeRedondeaHaciaAbajo() {
        let progreso = BookProgress(totalPages: 3, currentPage: 2)
        #expect(progreso.percentage == 66)
    }

    @Test func sinTotalNoHayPorcentaje() {
        let progreso = BookProgress(totalPages: nil, currentPage: 50)
        #expect(progreso.percentage == nil)
    }

    @Test func conTotalCeroNoHayPorcentaje() {
        let progreso = BookProgress(totalPages: 0, currentPage: 0)
        #expect(progreso.percentage == nil)
    }

    @Test func enLaUltimaPaginaEsElCienPorCien() {
        let progreso = BookProgress(totalPages: 250, currentPage: 250)
        #expect(progreso.percentage == 100)
    }

    // MARK: - Reglas (normalized)

    @Test func unTotalNegativoOCeroSeQuita() {
        #expect(BookProgress(totalPages: -5).normalized().totalPages == nil)
        #expect(BookProgress(totalPages: 0).normalized().totalPages == nil)
    }

    @Test func laPaginaNuncaEsNegativa() {
        let progreso = BookProgress(totalPages: 100, currentPage: -3).normalized()
        #expect(progreso.currentPage == 0)
    }

    @Test func laPaginaNoSuperaElTotal() {
        let progreso = BookProgress(totalPages: 100, currentPage: 150).normalized()
        #expect(progreso.currentPage == 100)
    }

    @Test func bajarElTotalRecortaLaPagina() {
        var progreso = BookProgress(totalPages: 300, currentPage: 200)
        progreso.totalPages = 150
        #expect(progreso.normalized().currentPage == 150)
    }

    @Test func sinTotalLaPaginaNoSeRecorta() {
        let progreso = BookProgress(totalPages: nil, currentPage: 900).normalized()
        #expect(progreso.currentPage == 900)
    }

    @Test func vacioSoloSinTotalYEnLaPaginaCero() {
        #expect(BookProgress().isEmpty)
        #expect(BookProgress(currentPage: 1).isEmpty == false)
        #expect(BookProgress(totalPages: 10).isEmpty == false)
    }

    // MARK: - Resumen de la fila

    @Test func resumenConTotal() {
        let progreso = BookProgress(totalPages: 300, currentPage: 120)
        #expect(progreso.summary == "Pág. 120 de 300 · 40 %")
    }

    @Test func resumenSinTotal() {
        let progreso = BookProgress(totalPages: nil, currentPage: 120)
        #expect(progreso.summary == "Pág. 120")
    }

    @Test func sinNadaQueMostrarNoHayResumen() {
        #expect(BookProgress().summary == nil)
    }

    // MARK: - Lectura de los campos

    @Test func parsePagesConTextoValido() {
        #expect(BookProgress.parsePages("120") == 120)
        #expect(BookProgress.parsePages("0") == 0)
    }

    @Test func parsePagesQuitaEspacios() {
        #expect(BookProgress.parsePages("  42 ") == 42)
    }

    @Test func parsePagesRechazaVacioNegativoYTexto() {
        #expect(BookProgress.parsePages("") == nil)
        #expect(BookProgress.parsePages("   ") == nil)
        #expect(BookProgress.parsePages("-3") == nil)
        #expect(BookProgress.parsePages("abc") == nil)
        #expect(BookProgress.parsePages("12a") == nil)
    }

    // MARK: - ProgressPlugin

    /// Un plugin ya cargado con el almacenamiento en memoria (uno nuevo si no se pasa).
    /// El Mock se crea dentro de la función y no como valor por defecto del parámetro:
    /// un valor por defecto se evalúa fuera del MainActor y Swift avisa.
    private func makePlugin(_ almacen: MockPluginStorage<BookProgress>? = nil) async -> ProgressPlugin {
        let plugin = ProgressPlugin(config: makeTestConfig(), storage: almacen ?? MockPluginStorage())
        await plugin.load()
        return plugin
    }

    @Test func alCargarSinDatosNoHayProgreso() async {
        let plugin = await makePlugin()
        #expect(plugin.progress(for: libro) == nil)
    }

    @Test func setProgressAñadeElProgreso() async {
        let plugin = await makePlugin()
        plugin.setProgress(BookProgress(totalPages: 300, currentPage: 10), for: libro)
        #expect(plugin.progress(for: libro)?.currentPage == 10)
    }

    @Test func setProgressSustituyeElProgresoDelMismoLibro() async throws {
        let almacen = MockPluginStorage<BookProgress>()
        let plugin = await makePlugin(almacen)
        plugin.setProgress(BookProgress(totalPages: 300, currentPage: 10), for: libro)
        plugin.setProgress(BookProgress(totalPages: 300, currentPage: 90), for: libro)
        #expect(plugin.progress(for: libro)?.currentPage == 90)
        await plugin.lastSave?.value  // el guardado es asíncrono: se espera a que acabe
        #expect(try await almacen.load().count == 1)
    }

    @Test func setProgressAplicaLasReglas() async {
        let plugin = await makePlugin()
        plugin.setProgress(BookProgress(totalPages: 100, currentPage: 400), for: libro)
        #expect(plugin.progress(for: libro)?.currentPage == 100)
    }

    @Test func setProgressConDatosVaciosBorraLaEntrada() async {
        let plugin = await makePlugin()
        plugin.setProgress(BookProgress(totalPages: 300, currentPage: 10), for: libro)
        plugin.setProgress(BookProgress(totalPages: nil, currentPage: 0), for: libro)
        #expect(plugin.progress(for: libro) == nil)
    }

    @Test func elProgresoDeUnLibroNoAfectaAOtro() async {
        let plugin = await makePlugin()
        let otro = UUID()
        plugin.setProgress(BookProgress(currentPage: 5), for: libro)
        plugin.setProgress(BookProgress(currentPage: 7), for: otro)
        #expect(plugin.progress(for: libro)?.currentPage == 5)
        #expect(plugin.progress(for: otro)?.currentPage == 7)
    }

    @Test func loGuardadoSeRecuperaEnOtroPlugin() async {
        let almacen = MockPluginStorage<BookProgress>()
        let primero = await makePlugin(almacen)
        primero.setProgress(BookProgress(totalPages: 300, currentPage: 120), for: libro)
        await primero.lastSave?.value
        let segundo = await makePlugin(almacen)
        #expect(segundo.progress(for: libro) == BookProgress(totalPages: 300, currentPage: 120))
    }

    @Test func elProgresoSobreviveAGuardarYLeerEnJSON() throws {
        let entrada = BookEntry(bookID: libro, value: BookProgress(totalPages: 300, currentPage: 120))
        let data = try JSONEncoder().encode([entrada])
        let leido = try JSONDecoder().decode([BookEntry<BookProgress>].self, from: data)
        #expect(leido.first?.bookID == libro)
        #expect(leido.first?.value == entrada.value)
    }

    @Test func sinFicheroSeQuedanLosDatosDeEjemplo() async {
        let plugin = ProgressPlugin(config: makeTestConfig(), storage: FailingPluginStorage())
        await plugin.load()
        #expect(plugin.progress(for: Book.sampleWindID)?.percentage == 35)
    }

    @Test func alAvisarDelBorradoSeBorraSuProgreso() async {
        let libro = Book(title: "Con progreso")
        let plugin = await makePlugin()
        plugin.setProgress(BookProgress(totalPages: 100, currentPage: 10), for: libro.id)

        plugin.willDeleteBook(libro)

        #expect(plugin.progress(for: libro.id) == nil)
    }

    // MARK: - Ajuste (feature flag en ejecución)

    @Test func elProgresoEstaApagadoPorDefecto() async {
        let plugin = await makePlugin()
        let registry = PluginRegistry()
        registry.register(plugin)
        let libro = Book(title: "Con progreso")
        plugin.setProgress(BookProgress(totalPages: 100, currentPage: 10), for: libro.id)

        #expect(plugin.isEnabled == false)
        #expect(registry.bookRowViews(for: libro).isEmpty)
        #expect(registry.bookDetailViews(for: libro).isEmpty)
        #expect(registry.settingsViews().count == 1)  // el interruptor sigue en Ajustes
    }

    @Test func alEncenderloSeVenSusVistasYSeConservanLosDatos() async {
        let config = makeTestConfig()
        let plugin = ProgressPlugin(config: config, storage: MockPluginStorage())
        await plugin.load()
        let registry = PluginRegistry()
        registry.register(plugin)
        let libro = Book(title: "Con progreso")
        plugin.setProgress(BookProgress(totalPages: 100, currentPage: 10), for: libro.id)

        config.showProgress = true

        #expect(registry.bookRowViews(for: libro).count == 1)
        #expect(registry.bookDetailViews(for: libro).count == 1)
        #expect(plugin.progress(for: libro.id)?.percentage == 10)
    }

    // MARK: - Integración con el ViewModel y el registro

    /// El ViewModel no conoce el plugin: al borrar un libro avisa al registro y el
    /// plugin borra su progreso. El de los demás libros se queda.
    @Test("Al borrar un libro en la biblioteca, el plugin borra su progreso")
    func alBorrarElLibroEnElViewModelSeBorraSuProgreso() async {
        let borrado = Book(title: "Se borra")
        let otro = Book(title: "Se queda")
        let plugin = await makePlugin()
        plugin.setProgress(BookProgress(totalPages: 300, currentPage: 120), for: borrado.id)
        plugin.setProgress(BookProgress(currentPage: 7), for: otro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [borrado, otro]), registry: registry)

        viewModel.removeBook(id: borrado.id)

        #expect(plugin.progress(for: borrado.id) == nil)
        #expect(plugin.progress(for: otro.id) != nil)
    }
}
#endif
