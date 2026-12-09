#if Prestamos
import Foundation
import Testing
@testable import inkd

/// O1 Préstamos: reglas del préstamo y datos del plugin.
struct LoansTests {
    @Test func prestarQuitaEspaciosYRechazaUnNombreVacio() {
        #expect(Loan.lend(to: "  Ana ")?.person == "Ana")
        #expect(Loan.lend(to: "   ") == nil)
    }

    @Test func laFechaDelPrestamoNoPuedeSerFutura() {
        let ahora = Date(timeIntervalSince1970: 1_000_000)
        var prestamo = Loan(person: "Ana", date: ahora)
        let futura = prestamo.setDate(ahora.addingTimeInterval(60), now: ahora)
        #expect(futura == false)
        #expect(prestamo.date == ahora)
        let pasada = prestamo.setDate(ahora.addingTimeInterval(-60), now: ahora)
        #expect(pasada)
    }

    @Test func alBorrarElLibroSeBorraSuPrestamo() async {
        let plugin = LoansPlugin(config: makeTestConfig(), storage: MockPluginStorage())
        await plugin.load()
        let libro = Book(title: "A")
        plugin.setLoan(Loan.lend(to: "Ana"), for: libro.id)
        #expect(plugin.loan(for: libro.id)?.summary == "Prestado a Ana")
        plugin.willDeleteBook(libro)
        #expect(plugin.loan(for: libro.id) == nil)
    }

    // Prueba de integración: ViewModel + registro + plugin, juntos. Solo el almacenamiento es un espía.
    @Test("Al borrar un libro en la biblioteca, el plugin borra su préstamo")
    func deletingBookDeletesItsLoan() async {
        let libro = Book(title: "Con datos")
        let plugin = LoansPlugin(config: makeTestConfig(), storage: MockPluginStorage())
        await plugin.load()
        plugin.setLoan(Loan.lend(to: "Ana"), for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.loan(for: libro.id) == nil)
    }
}
#endif
