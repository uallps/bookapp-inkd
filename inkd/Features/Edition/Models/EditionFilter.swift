#if Edicion
import Foundation

/// Original Formato y edición: filtro de la biblioteca por formato. `.all` no filtra;
/// `.format` deja solo los libros con ese formato.
enum EditionFilter: Hashable {
    case all
    case format(BookFormat)

    /// Las opciones del selector: Todos y cada formato.
    static let options: [EditionFilter] = [.all] + BookFormat.allCases.map { .format($0) }

    /// El texto que se ve en el selector del filtro.
    var title: String {
        switch self {
        case .all: return "Todos"
        case .format(let format): return format.title
        }
    }

    /// ¿Pasa el filtro un libro con este formato (`nil` = sin indicar)?
    func matches(_ format: BookFormat?) -> Bool {
        switch self {
        case .all: return true
        case .format(let wanted): return format == wanted
        }
    }
}
#endif
