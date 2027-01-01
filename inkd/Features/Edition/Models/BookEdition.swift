#if Edicion
import Foundation

/// Original Formato y edición: en qué formato se tiene el ejemplar.
enum BookFormat: String, Codable, CaseIterable {
    case paper
    case ebook
    case audiobook

    /// El texto que se ve en la fila, el detalle y el filtro.
    var title: String {
        switch self {
        case .paper: return "Papel"
        case .ebook: return "Ebook"
        case .audiobook: return "Audiolibro"
        }
    }
}

/// Original Formato y edición: los datos del ejemplar de un libro. Todos son opcionales:
/// sin formato es `nil` y sin editorial o idioma es un texto vacío. Los textos se guardan
/// tal como se escriben (para no comerse los espacios mientras se escribe) y se limpian
/// al mostrarlos.
struct BookEdition: Codable, Equatable {
    var format: BookFormat?
    var publisher = ""
    var language = ""

    /// «Audiolibro · Minotauro · Español», solo con lo que esté indicado, o `nil` si no hay nada.
    var summary: String? {
        let parts = [format?.title, Self.clean(publisher), Self.clean(language)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Sin ningún dato: el plugin no guarda entrada para el libro.
    var isEmpty: Bool { summary == nil }

    /// El texto sin espacios al principio ni al final, o `nil` si queda vacío.
    private static func clean(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
#endif
