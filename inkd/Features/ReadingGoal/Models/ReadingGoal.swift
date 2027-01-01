#if ObjetivoAnual
import Foundation

/// Objetivo anual: cuántos libros se quieren leer en un año y cuántos se han terminado.
/// Es un valor calculado con las fechas guardadas: no se guarda, así no puede quedar
/// desincronizado.
struct ReadingGoal: Equatable {
    let year: Int
    /// Los libros que se quieren leer en el año (al menos 1).
    let target: Int
    /// Los libros terminados dentro del año.
    let readThisYear: Int

    /// `year` y `calendar` son parámetros para poder probarlo con un año y una zona fijos.
    init(target: Int, finishedDates: [Date], year: Int, calendar: Calendar = .current) {
        self.year = year
        self.target = max(target, 1)
        readThisYear = finishedDates.filter { calendar.component(.year, from: $0) == year }.count
    }

    /// Porcentaje de la meta, redondeado hacia abajo. Al superarla se queda en 100.
    var percentage: Int {
        min(readThisYear * 100 / target, 100)
    }

    /// Resumen para debajo de la lista: «Objetivo 2026: 7 de 20 · 35 %».
    var summary: String {
        "Objetivo \(year): \(readThisYear) de \(target) · \(percentage) %"
    }
}
#endif
