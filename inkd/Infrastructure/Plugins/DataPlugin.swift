import Foundation

/// Plugin con datos propios ligados a los libros. El registro le avisa de lo que pasa
/// con los libros (patrón observador).
protocol DataPlugin: FeaturePlugin {
    /// Antes de borrar el libro: todavía se puede consultar.
    func willDeleteBook(_ book: Book)
    /// Después de borrarlo: ya solo queda su id.
    func didDeleteBook(id: UUID)
    /// El libro ha cambiado de estado de lectura (`book` ya tiene el estado nuevo).
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus)
}

/// No todos los plugins necesitan todos los avisos: por defecto no hacen nada.
extension DataPlugin {
    func didDeleteBook(id: UUID) {}
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {}
}
