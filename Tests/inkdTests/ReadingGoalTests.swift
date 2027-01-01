#if ObjetivoAnual
import Foundation
import Testing
@testable import inkd

/// Original Objetivo anual: recuento por año, porcentaje y resumen; el plugin con su
/// almacenamiento propio, su reacción al cambio de estado y su integración con el registro.
/// Solo se compilan con el trait `ObjetivoAnual` (swift test --traits ObjetivoAnual).
@Suite("Característica: Objetivo anual")
struct ReadingGoalTests {
    /// Calendario fijo (gregoriano y UTC): el año de cada fecha no depende del equipo.
    private let calendario: Calendar = {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(identifier: "UTC")!
        return calendario
    }()

    private func fecha(_ año: Int, _ mes: Int, _ dia: Int) -> Date {
        calendario.date(from: DateComponents(year: año, month: mes, day: dia))!
    }

    // MARK: - Modelo

    @Test func soloCuentanLosLibrosTerminadosEseAño() {
        let fechas = [fecha(2025, 12, 31), fecha(2026, 1, 1), fecha(2026, 6, 15), fecha(2027, 1, 1)]
        let objetivo = ReadingGoal(target: 10, finishedDates: fechas, year: 2026, calendar: calendario)
        #expect(objetivo.readThisYear == 2)
    }

    @Test func porcentajeRedondeaHaciaAbajo() {
        let fechas = Array(repeating: fecha(2026, 3, 1), count: 7)
        let objetivo = ReadingGoal(target: 20, finishedDates: fechas, year: 2026, calendar: calendario)
        #expect(objetivo.percentage == 35)
        let tercio = ReadingGoal(target: 3, finishedDates: [fecha(2026, 3, 1)], year: 2026, calendar: calendario)
        #expect(tercio.percentage == 33)
    }

    @Test func alSuperarLaMetaSeQuedaEnCienPorCien() {
        let fechas = Array(repeating: fecha(2026, 3, 1), count: 6)
        let objetivo = ReadingGoal(target: 5, finishedDates: fechas, year: 2026, calendar: calendario)
        #expect(objetivo.readThisYear == 6)
        #expect(objetivo.percentage == 100)
    }

    @Test func unaMetaCeroONegativaPasaAUno() {
        #expect(ReadingGoal(target: 0, finishedDates: [], year: 2026).target == 1)
        #expect(ReadingGoal(target: -4, finishedDates: [], year: 2026).target == 1)
    }

    @Test func resumen() {
        let fechas = Array(repeating: fecha(2026, 3, 1), count: 7)
        let objetivo = ReadingGoal(target: 20, finishedDates: fechas, year: 2026, calendar: calendario)
        #expect(objetivo.summary == "Objetivo 2026: 7 de 20 · 35 %")
        let vacio = ReadingGoal(target: 12, finishedDates: [], year: 2026, calendar: calendario)
        #expect(vacio.summary == "Objetivo 2026: 0 de 12 · 0 %")
    }

    // MARK: - ReadingGoalPlugin

    /// Un plugin ya cargado con el almacenamiento en memoria (uno nuevo si no se pasa).
    private func makePlugin(_ almacen: MockPluginStorage<Date>? = nil,
                            config: AppConfig? = nil) async -> ReadingGoalPlugin {
        let plugin = ReadingGoalPlugin(config: config ?? makeTestConfig(), storage: almacen ?? MockPluginStorage())
        await plugin.load()
        return plugin
    }

    @Test func alPasarALeidoSeApuntaLaFechaYSeGuarda() async throws {
        let almacen = MockPluginStorage<Date>()
        let plugin = await makePlugin(almacen)
        let libro = Book(title: "Dune", status: .read)

        plugin.bookDidChangeStatus(libro, from: .reading)

        #expect(plugin.finishedAt(for: libro.id) != nil)
        await plugin.lastSave?.value  // el guardado es asíncrono: se espera a que acabe
        #expect(try await almacen.load().first?.bookID == libro.id)
    }

    @Test func alSalirDeLeidoSeQuitaLaFecha() async {
        let plugin = await makePlugin()
        var libro = Book(title: "Dune", status: .read)
        plugin.bookDidChangeStatus(libro, from: .reading)

        libro.status = .toRead
        plugin.bookDidChangeStatus(libro, from: .read)

        #expect(plugin.finishedAt(for: libro.id) == nil)
    }

    @Test func pasarDePorLeerALeyendoNoApuntaNada() async {
        let plugin = await makePlugin()
        let libro = Book(title: "Dune", status: .reading)
        plugin.bookDidChangeStatus(libro, from: .toRead)
        #expect(plugin.finishedAt(for: libro.id) == nil)
    }

    @Test func elObjetivoCuentaSoloLosLibrosLeidosDeLaBiblioteca() async {
        let plugin = await makePlugin()
        let leido = Book(title: "Leído", status: .read)
        let otro = Book(title: "También leído", status: .read)
        plugin.bookDidChangeStatus(leido, from: .reading)
        plugin.bookDidChangeStatus(otro, from: .reading)

        // `otro` no está en la lista que recibe (por ejemplo, es de otro almacenamiento).
        let objetivo = plugin.goal(for: [leido, Book(title: "Sin leer")])

        #expect(objetivo.readThisYear == 1)
        #expect(objetivo.target == 12)
    }

    @Test func laMetaSaleDeLosAjustes() async {
        let suiteName = "ReadingGoalTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let config = AppConfig(defaults: defaults)
        let plugin = await makePlugin(config: config)

        config.readingGoal = 30

        #expect(plugin.goal(for: []).target == 30)
    }

    @Test func loGuardadoSeRecuperaEnOtroPlugin() async {
        let almacen = MockPluginStorage<Date>()
        let primero = await makePlugin(almacen)
        let libro = Book(title: "Dune", status: .read)
        primero.bookDidChangeStatus(libro, from: .reading)
        await primero.lastSave?.value

        let segundo = await makePlugin(almacen)

        #expect(segundo.finishedAt(for: libro.id) == primero.finishedAt(for: libro.id))
    }

    @Test func alAvisarDelBorradoSeBorraSuFecha() async {
        let plugin = await makePlugin()
        let libro = Book(title: "Dune", status: .read)
        plugin.bookDidChangeStatus(libro, from: .reading)

        plugin.willDeleteBook(libro)

        #expect(plugin.finishedAt(for: libro.id) == nil)
    }

    // MARK: - Ajuste (feature flag en ejecución)

    @Test("Encendido por defecto, aporta su sección debajo de la lista")
    func encendidoPorDefecto() async {
        let plugin = await makePlugin()
        let registry = PluginRegistry()
        registry.register(plugin)

        let vistas = registry.libraryActionViews(for: Book.samples)

        #expect(plugin.isEnabled)
        #expect(vistas.count == 1)
    }

    @Test("Apagado no aporta vistas, pero su ajuste sigue en Ajustes")
    func apagadoNoAportaVistas() async {
        let suiteName = "ReadingGoalTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let config = AppConfig(defaults: defaults)
        let plugin = await makePlugin(config: config)
        let registry = PluginRegistry()
        registry.register(plugin)

        config.showReadingGoal = false

        #expect(plugin.isEnabled == false)
        #expect(registry.libraryActionViews(for: Book.samples).isEmpty)
        #expect(registry.settingsViews().count == 1)
    }

    @Test("Apagado sigue apuntando y al reactivarlo los datos están")
    func alReactivarloSeConservanLosDatos() async {
        let suiteName = "ReadingGoalTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let config = AppConfig(defaults: defaults)
        let plugin = await makePlugin(config: config)
        let antes = Book(title: "Antes", status: .read)
        let durante = Book(title: "Durante", status: .read)
        plugin.bookDidChangeStatus(antes, from: .reading)
        config.showReadingGoal = false
        plugin.bookDidChangeStatus(durante, from: .reading)

        config.showReadingGoal = true

        #expect(plugin.goal(for: [antes, durante]).readThisYear == 2)
    }

    // MARK: - Integración con el ViewModel y el registro

    /// El ViewModel no conoce el plugin: avisa al registro y el plugin reacciona.
    @Test("Cambiar el estado en la biblioteca apunta y quita la fecha")
    func elCambioDeEstadoEnElViewModelApuntaLaFecha() async {
        let libro = Book(title: "Dune", status: .reading)
        let plugin = await makePlugin()
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.advanceStatus(id: libro.id)  // Leyendo → Leído
        #expect(plugin.finishedAt(for: libro.id) != nil)
        #expect(plugin.goal(for: viewModel.books).readThisYear == 1)

        viewModel.advanceStatus(id: libro.id)  // Leído → Por leer
        #expect(plugin.finishedAt(for: libro.id) == nil)
        #expect(plugin.goal(for: viewModel.books).readThisYear == 0)
    }

    @Test("Al borrar un libro en la biblioteca, el plugin borra su fecha")
    func alBorrarElLibroEnElViewModelSeBorraSuFecha() async {
        let borrado = Book(title: "Se borra", status: .read)
        let otro = Book(title: "Se queda", status: .read)
        let plugin = await makePlugin()
        plugin.bookDidChangeStatus(borrado, from: .reading)
        plugin.bookDidChangeStatus(otro, from: .reading)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [borrado, otro]), registry: registry)

        viewModel.removeBook(id: borrado.id)

        #expect(plugin.finishedAt(for: borrado.id) == nil)
        #expect(plugin.finishedAt(for: otro.id) != nil)
    }
}
#endif
