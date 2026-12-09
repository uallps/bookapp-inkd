import SwiftUI

/// Plugin que filtra la biblioteca: aporta sus controles encima de la lista y decide
/// qué libros se ven. Es el punto de extensión que necesita F3 (filtrar por categoría).
protocol LibraryFilterPlugin: FeaturePlugin {
    associatedtype FilterContent: View

    /// Con el plugin apagado ni se ven sus controles ni filtra.
    var isEnabled: Bool { get }

    /// Los controles del filtro, a partir de los libros de la biblioteca.
    @ViewBuilder func libraryFilterView(for books: [Book]) -> FilterContent
    /// Los libros que pasan el filtro, en su orden.
    func filter(_ books: [Book]) -> [Book]
}
