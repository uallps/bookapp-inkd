#if Abandonados
import Foundation

/// O3 Abandonados (DNF): en qué página y por qué se dejó un libro.
/// Un libro sin `Abandonment` no está abandonado.
struct Abandonment: Codable, Equatable {
    /// Página en la que se dejó, si se indica (siempre positiva).
    var page: Int?
    /// Por qué se dejó; vacío si no se dice.
    var reason: String
    var date: Date

    /// Un abandono a partir de lo escrito en el formulario. La página y el motivo son opcionales.
    static func make(page: String, reason: String, date: Date = Date()) -> Abandonment {
        let number = Int(page.trimmingCharacters(in: .whitespaces))
        return Abandonment(
            page: number.flatMap { $0 > 0 ? $0 : nil },
            reason: reason.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date)
    }

    /// Texto de la fila: «Abandonado en la pág. 120: no me enganchó».
    var summary: String {
        var text = "Abandonado"
        if let page { text += " en la pág. \(page)" }
        if !reason.isEmpty { text += ": \(reason)" }
        return text
    }
}
#endif
