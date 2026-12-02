#if Categorias
import Foundation

/// F3: filtro de la biblioteca por categoría. `.all` no filtra; `.uncategorized` deja los
/// libros sin categoría; `.category` deja los de esa categoría (sin distinguir mayúsculas).
enum CategoryFilter: Hashable {
    case all
    case uncategorized
    case category(String)

    /// El texto que se ve en el selector del filtro.
    var title: String {
        switch self {
        case .all: return "Todas"
        case .uncategorized: return "Sin categoría"
        case .category(let name): return name
        }
    }

    /// ¿Pasa el filtro un libro con esta categoría (`nil` = sin categoría)?
    func matches(_ name: String?) -> Bool {
        switch self {
        case .all:
            return true
        case .uncategorized:
            return name == nil
        case .category(let wanted):
            return name?.caseInsensitiveCompare(wanted) == .orderedSame
        }
    }
}

/// Reglas de los nombres de categoría.
enum CategoryName {
    /// El nombre sin espacios al principio ni al final, o `nil` si queda vacío.
    /// Se usa para mostrar, comparar y filtrar; el texto guardado no se recorta
    /// para no comerse los espacios mientras se escribe.
    static func clean(_ text: String?) -> String? {
        guard let text else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Los nombres sin repetir (sin distinguir mayúsculas; se conserva la primera
    /// escritura) y ordenados alfabéticamente.
    static func unique(_ names: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for name in names where seen.insert(name.lowercased()).inserted {
            result.append(name)
        }
        return result.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
}
#endif
