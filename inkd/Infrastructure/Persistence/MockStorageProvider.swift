/// Almacenamiento en memoria, para pruebas y vistas previas: no escribe nada en disco.
final class MockStorageProvider: BookStorageProvider {
    private var storedBooks: [Book]

    /// Por defecto, dos libros de prueba (los de las pruebas); una vista previa puede pasar
    /// otros, por ejemplo `MockStorageProvider.exampleBooks` o `[]` para ver la lista vacía.
    init(books: [Book] = [
        Book(title: "Libro de prueba 1"),
        Book(title: "Libro de prueba 2", author: "Autora de prueba", status: .read)
    ]) {
        storedBooks = books
    }

    /// Libros de ejemplo con todos los casos: cada estado, sin autor y un título muy largo.
    /// Los usan las vistas previas, en un solo sitio.
    static let exampleBooks = [
        Book(title: "Cien años de soledad", author: "Gabriel García Márquez", status: .read),
        Book(title: "El nombre del viento", author: "Patrick Rothfuss", status: .reading),
        Book(title: "El principito", author: "Antoine de Saint-Exupéry"),
        Book(title: "Un libro sin autor", status: .reading),
        Book(title: "Una historia con un título tan largo que no cabe en una sola línea de la lista",
             author: "Alguien con un nombre también bastante largo", status: .read),
    ]

    func loadBooks() async throws -> [Book] {
        storedBooks
    }

    func saveBooks(books: [Book]) async throws {
        storedBooks = books
    }
}
