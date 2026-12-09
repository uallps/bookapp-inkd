import Foundation
import Observation

@Observable
final class LibraryViewModel {
    /// Cada cambio en la biblioteca (añadir, borrar, cambiar estado o editar en el detalle) se guarda.
    var books: [Book] = Book.samples {
        didSet { save() }
    }

    @ObservationIgnored private let storageProvider: BookStorageProvider
    @ObservationIgnored private let registry: PluginRegistry
    @ObservationIgnored private var loaded = false

    /// El último guardado lanzado. Las pruebas esperan a que termine con
    /// `await viewModel.lastSave?.value` antes de comprobar qué se ha guardado.
    @ObservationIgnored private(set) var lastSave: _Concurrency.Task<Void, Never>?

    /// Por defecto guarda en JSON y avisa al registro de la app; las pruebas le pasan
    /// un MockStorageProvider y su propio registro.
    init(storageProvider: BookStorageProvider = JSONStorageProvider(),
         registry: PluginRegistry = .shared) {
        self.storageProvider = storageProvider
        self.registry = registry
        _Concurrency.Task { await loadBooks() }
    }

    /// Carga los libros guardados, solo la primera vez que se llama.
    /// Si aún no hay fichero, se quedan los libros de ejemplo.
    func loadBooks() async {
        guard !loaded else { return }
        loaded = true
        do {
            books = try await storageProvider.loadBooks()
        } catch {
            print("No se han cargado libros: \(error)")
        }
    }

    /// Alta de un libro. Si el título está vacío no se añade nada y devuelve `false`.
    @discardableResult
    func addBook(title: String, author: String? = nil) -> Bool {
        guard let title = Book.cleanTitle(title) else { return false }
        books.append(Book(title: title, author: Book.cleanAuthor(author)))
        return true
    }

    /// Borra un libro. El ViewModel no sabe qué plugins hay: avisa al registro antes y
    /// después, y el registro avisa a cada plugin de datos (observador).
    func removeBook(id: UUID) {
        guard let book = book(id: id) else { return }
        registry.notifyBookWillBeDeleted(book)
        books.removeAll { $0.id == id }
        registry.notifyBookDidDelete(id: id)
    }

    /// El libro con ese id, si sigue en la biblioteca.
    func book(id: UUID) -> Book? {
        books.first { $0.id == id }
    }

    /// Sustituye el libro que tiene el mismo id (la usa el detalle al editar).
    /// Un título vacío no se guarda: el libro conserva el que tenía.
    /// Todos los cambios de estado pasan por aquí (también `setStatus`).
    func updateBook(_ book: Book) {
        guard let index = books.firstIndex(where: { $0.id == book.id }) else { return }
        var book = book
        if Book.cleanTitle(book.title) == nil {
            book.title = books[index].title
        }
        book.author = Book.cleanAuthor(book.author)
        let oldStatus = books[index].status
        books[index] = book
        if book.status != oldStatus {
            registry.notifyBookDidChangeStatus(book, from: oldStatus)
        }
    }

    func setStatus(id: UUID, _ status: ReadingStatus) {
        guard var book = book(id: id) else { return }
        book.status = status
        updateBook(book)
    }

    /// Pasa el libro al estado siguiente (lo usa el botón de la fila).
    func advanceStatus(id: UUID) {
        guard let book = book(id: id) else { return }
        setStatus(id: id, book.status.next)
    }

    /// Guarda la biblioteca completa. `_Concurrency.Task` es la tarea asíncrona de Swift
    /// (se escribe con el módulo delante por costumbre de la plantilla, donde había un modelo `Task`).
    private func save() {
        let books = books
        lastSave = _Concurrency.Task {
            do {
                try await storageProvider.saveBooks(books: books)
            } catch {
                print("No se han guardado los libros: \(error)")
            }
        }
    }
}
