#if Estadisticas
import Foundation
import Testing
@testable import inkd

/// F5 Estadísticas: total de libros y recuento por estado de lectura.
/// Solo se compilan con el trait `Estadisticas` (swift test --traits Estadisticas).
struct StatisticsTests {
    private func makeViewModel() async -> LibraryViewModel {
        let viewModel = LibraryViewModel(storageProvider: MockStorageProvider())
        await viewModel.loadBooks()
        return viewModel
    }

    @Test func unaBibliotecaVaciaTieneTodosLosRecuentosACero() {
        let statistics = LibraryStatistics(books: [])
        #expect(statistics.total == 0)
        for status in ReadingStatus.allCases {
            #expect(statistics.count(for: status) == 0)
        }
    }

    @Test func cuentaElTotalYLosLibrosDeCadaEstado() {
        let books = [
            Book(title: "A", status: .read),
            Book(title: "B", status: .reading),
            Book(title: "C", status: .read),
        ]
        let statistics = LibraryStatistics(books: books)
        #expect(statistics.total == 3)
        #expect(statistics.count(for: .toRead) == 0)
        #expect(statistics.count(for: .reading) == 1)
        #expect(statistics.count(for: .read) == 2)
    }

    @Test func losRecuentosInicialesIncluyenLosEstadosSinLibros() async {
        let viewModel = await makeViewModel()
        let statistics = LibraryStatistics(books: viewModel.books)
        #expect(statistics.total == 2)
        #expect(statistics.count(for: .toRead) == 1)
        #expect(statistics.count(for: .reading) == 0)
        #expect(statistics.count(for: .read) == 1)
    }

    @Test func unAltaAumentaElTotalYPorLeer() async {
        let viewModel = await makeViewModel()
        #expect(viewModel.addBook(title: "Dune"))

        let statistics = LibraryStatistics(books: viewModel.books)
        #expect(statistics.total == 3)
        #expect(statistics.count(for: .toRead) == 2)
        #expect(statistics.count(for: .reading) == 0)
        #expect(statistics.count(for: .read) == 1)
    }

    @Test func unAltaInvalidaNoCambiaLosRecuentos() async {
        let viewModel = await makeViewModel()
        let antes = LibraryStatistics(books: viewModel.books)

        #expect(viewModel.addBook(title: "   ") == false)

        #expect(LibraryStatistics(books: viewModel.books) == antes)
    }

    @Test func cambiarDeEstadoMueveElRecuentoSinCambiarElTotal() async {
        let viewModel = await makeViewModel()
        let id = viewModel.books[0].id   // empieza «Por leer»
        viewModel.advanceStatus(id: id)

        let statistics = LibraryStatistics(books: viewModel.books)
        #expect(statistics.total == 2)
        #expect(statistics.count(for: .toRead) == 0)
        #expect(statistics.count(for: .reading) == 1)
        #expect(statistics.count(for: .read) == 1)
    }

    @Test func borrarReduceElTotalYSoloElEstadoDelLibro() async {
        let viewModel = await makeViewModel()
        let borrado = viewModel.books[0].id   // está «Por leer»
        viewModel.removeBook(id: borrado)

        let statistics = LibraryStatistics(books: viewModel.books)
        #expect(statistics.total == 1)
        #expect(statistics.count(for: .toRead) == 0)
        #expect(statistics.count(for: .reading) == 0)
        #expect(statistics.count(for: .read) == 1)
    }

    @Test func elPluginCalculaConLosLibrosQueRecibe() {
        let plugin = StatisticsPlugin(config: makeTestConfig())
        let books = Book.samples
        let statistics = plugin.statistics(for: books)

        #expect(statistics.total == 3)
        #expect(statistics.count(for: .toRead) == 1)
        #expect(statistics.count(for: .reading) == 1)
        #expect(statistics.count(for: .read) == 1)
    }

    @Test func elAjusteActivaYDesactivaElPlugin() {
        let suiteName = "StatisticsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let config = AppConfig(defaults: defaults)
        let plugin = StatisticsPlugin(config: config)
        #expect(plugin.isEnabled)
        config.showStatistics = false
        #expect(plugin.isEnabled == false)
    }
}
#endif
