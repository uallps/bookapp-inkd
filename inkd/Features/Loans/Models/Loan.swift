#if Prestamos
import Foundation

/// O1 Préstamos: a quién se ha dejado un libro y desde cuándo.
/// Un libro sin `Loan` está en casa.
struct Loan: Codable, Equatable {
    var person: String
    var date: Date

    /// Un préstamo nuevo, o `nil` si el nombre queda vacío.
    static func lend(to person: String, on date: Date = Date()) -> Loan? {
        let name = person.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : Loan(person: name, date: date)
    }

    /// Cambia la fecha del préstamo. No admite fechas futuras: devuelve `false` y no cambia nada.
    @discardableResult
    mutating func setDate(_ newDate: Date, now: Date = Date()) -> Bool {
        guard newDate <= now else { return false }
        date = newDate
        return true
    }

    /// Resumen para la fila de la biblioteca («Prestado a Lucía»).
    var summary: String { "Prestado a \(person)" }
}
#endif
