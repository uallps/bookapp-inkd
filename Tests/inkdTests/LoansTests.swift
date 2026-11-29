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
        let plugin = LoansPlugin(config: AppConfig(), storage: MockPluginStorage())
        await plugin.load()
        let libro = Book(title: "A")
        plugin.setLoan(Loan.lend(to: "Ana"), for: libro.id)
        #expect(plugin.loan(for: libro.id)?.summary == "Prestado a Ana")
        plugin.willDeleteBook(libro)
        #expect(plugin.loan(for: libro.id) == nil)
    }
}
#endif
