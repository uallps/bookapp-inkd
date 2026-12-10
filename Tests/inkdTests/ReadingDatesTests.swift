#if FechasLectura
import Foundation
import Testing
@testable import inkd

/// O2 Fechas de lectura: reglas de las fechas y reacción al cambio de estado.
struct ReadingDatesTests {
    private let ahora = Date(timeIntervalSince1970: 1_000_000)

    @Test func alEmpezarYTerminarSeApuntanLasFechas() {
        var fechas = ReadingDates()
        fechas.update(to: .reading, from: .toRead, now: ahora)
        #expect(fechas.startedAt == ahora)
        #expect(fechas.finishedAt == nil)
        fechas.update(to: .read, from: .reading, now: ahora.addingTimeInterval(60))
        #expect(fechas.startedAt == ahora)
        #expect(fechas.finishedAt == ahora.addingTimeInterval(60))
    }

    @Test func volverAPorLeerBorraLasFechas() {
        var fechas = ReadingDates(startedAt: ahora, finishedAt: ahora)
        fechas.update(to: .toRead, from: .read, now: ahora)
        #expect(fechas.isEmpty)
    }

    @Test func elFinNoPuedeSerAnteriorAlInicio() {
        var fechas = ReadingDates(startedAt: ahora)
        let valida = fechas.setFinishedAt(ahora.addingTimeInterval(-60))
        #expect(valida == false)
        #expect(fechas.finishedAt == nil)
    }

    /// El ViewModel no conoce el plugin: avisa al registro y el plugin reacciona.
    @Test func elCambioDeEstadoEnElViewModelApuntaLaFecha() async {
        let registry = PluginRegistry()
        let plugin = ReadingDatesPlugin(config: makeTestConfig(), storage: MockPluginStorage())
        await plugin.load()
        registry.register(plugin)
        let viewModel = LibraryViewModel(storageProvider: MockStorageProvider(), registry: registry)
        await viewModel.loadBooks()
        let id = viewModel.books[0].id

        viewModel.advanceStatus(id: id)
        #expect(plugin.dates(for: id).startedAt != nil)

        viewModel.removeBook(id: id)
        #expect(plugin.dates(for: id).isEmpty)
    }
}
#endif
