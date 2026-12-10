import Foundation
import Testing
@testable import inkd

/// Core: gestión de la biblioteca (alta, consulta, edición, cambio de estado, eliminación) y
/// persistencia. No hay vistas ni disco: se le pasa un espía en lugar del almacenamiento de
/// verdad y un registro de plugins propio.
@Suite("ViewModel: LibraryViewModel")
struct LibraryViewModelTests {
    /// Una biblioteca ya cargada con dos libros: «A» (por leer, sin autor) y «B» (leído, con autor).
    private let libroA = Book(title: "A")
    private let libroB = Book(title: "B", author: "Autora B", status: .read)

    private func loadedViewModel(_ libros: [Book]? = nil) async -> LibraryViewModel {
        await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: libros ?? [libroA, libroB]),
            registry: PluginRegistry())
    }

    // MARK: - Cargar

    @Test("Al cargar, los libros guardados sustituyen a los de ejemplo")
    func loadReplacesExamples() async {
        let viewModel = await loadedViewModel()
        #expect(viewModel.books.map(\.title) == ["A", "B"])
    }

    @Test("Si falla la carga, se quedan los libros de ejemplo")
    func failedLoadKeepsExamples() async {
        let storage = SpyBookStorageProvider()
        storage.failsOnLoad = true
        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())
        #expect(viewModel.books.contains { $0.title == "Cien años de soledad" })
    }

    @Test("Solo carga la primera vez")
    func loadsOnlyOnce() async {
        let storage = SpyBookStorageProvider(booksToLoad: [Book(title: "Primera carga")])
        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())

        storage.booksToLoad = [Book(title: "Segunda carga")]
        await viewModel.loadBooks()

        #expect(viewModel.books.map(\.title) == ["Primera carga"])
    }

    // MARK: - Alta

    @Test("Añadir un libro con título lo agrega al final")
    func addAppendsBook() async {
        let viewModel = await loadedViewModel()

        let añadido = viewModel.addBook(title: "Dune", author: "Frank Herbert")

        #expect(añadido)
        #expect(viewModel.books.last?.title == "Dune")
        #expect(viewModel.books.last?.author == "Frank Herbert")
        #expect(viewModel.books.last?.status == .toRead)
    }

    @Test("Añadir sin título no agrega nada", arguments: ["", "   ", " \n "])
    func addWithoutTitleDoesNothing(title: String) async {
        let viewModel = await loadedViewModel()

        let añadido = viewModel.addBook(title: title)

        #expect(añadido == false)
        #expect(viewModel.books.count == 2)
    }

    @Test("Añadir limpia el título y deja sin autor si está vacío")
    func addCleansTitleAndAuthor() async {
        let viewModel = await loadedViewModel()
        viewModel.addBook(title: "  Dune ", author: "   ")
        #expect(viewModel.books.last?.title == "Dune")
        #expect(viewModel.books.last?.author == nil)
    }

    // MARK: - Consulta

    @Test("Busca un libro por id")
    func findsBookByID() async {
        let viewModel = await loadedViewModel()
        #expect(viewModel.book(id: libroA.id)?.title == "A")
        #expect(viewModel.book(id: UUID()) == nil)
    }

    // MARK: - Edición

    @Test("Editar cambia título y autor de ese libro")
    func updateChangesTitleAndAuthor() async {
        let viewModel = await loadedViewModel()
        var libro = libroA
        libro.title = "Nuevo título"
        libro.author = "Nueva autora"

        viewModel.updateBook(libro)

        #expect(viewModel.books[0].title == "Nuevo título")
        #expect(viewModel.books[0].author == "Nueva autora")
        #expect(viewModel.books[1].title == "B")
    }

    @Test("Editar con título vacío conserva el anterior")
    func updateWithEmptyTitleKeepsOld() async {
        let viewModel = await loadedViewModel()
        var libro = libroA
        libro.title = "   "
        viewModel.updateBook(libro)
        #expect(viewModel.books[0].title == "A")
    }

    @Test("Editar con autor vacío lo quita")
    func updateWithEmptyAuthorRemovesIt() async {
        let viewModel = await loadedViewModel()
        var libro = libroB
        libro.author = ""
        viewModel.updateBook(libro)
        #expect(viewModel.books[1].author == nil)
    }

    // MARK: - Cambio de estado

    @Test("setStatus cambia el estado")
    func setStatusChangesStatus() async {
        let viewModel = await loadedViewModel()
        viewModel.setStatus(id: libroA.id, .read)
        #expect(viewModel.book(id: libroA.id)?.status == .read)
    }

    @Test("advanceStatus recorre los tres estados y vuelve al primero", arguments: [
        (1, ReadingStatus.reading), (2, .read), (3, .toRead),
    ])
    func advanceStatusCycles(times: Int, expected: ReadingStatus) async {
        let viewModel = await loadedViewModel()
        for _ in 0..<times {
            viewModel.advanceStatus(id: libroA.id)
        }
        #expect(viewModel.book(id: libroA.id)?.status == expected)
    }

    // MARK: - Eliminación

    @Test("Borrar quita solo ese libro")
    func removeDeletesOnlyThatBook() async {
        let viewModel = await loadedViewModel()
        viewModel.removeBook(id: libroA.id)
        #expect(viewModel.books.map(\.title) == ["B"])
        #expect(viewModel.book(id: libroA.id) == nil)
    }

    @Test("Con un id que no existe, nada cambia")
    func unknownIDChangesNothing() async {
        let viewModel = await loadedViewModel()
        let desconocido = UUID()

        viewModel.setStatus(id: desconocido, .read)
        viewModel.advanceStatus(id: desconocido)
        viewModel.updateBook(Book(id: desconocido, title: "Fantasma"))
        viewModel.removeBook(id: desconocido)

        #expect(viewModel.books.map(\.title) == ["A", "B"])
        #expect(viewModel.books[0].status == .toRead)
    }

    // MARK: - Guardar

    @Test("Cada cambio se guarda")
    func changesAreSaved() async {
        let storage = SpyBookStorageProvider(booksToLoad: [libroA])
        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())

        viewModel.addBook(title: "Dune")
        // El guardado es asíncrono: se espera a que termine antes de mirar el espía.
        await viewModel.lastSave?.value

        #expect(storage.savedLists.last?.map(\.title) == ["A", "Dune"])
    }

    @Test("Cambiar de estado, editar y borrar también se guardan")
    func everyOperationIsSaved() async {
        let storage = SpyBookStorageProvider(booksToLoad: [libroA, libroB])
        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())

        viewModel.advanceStatus(id: libroA.id)
        await viewModel.lastSave?.value
        #expect(storage.savedLists.last?[0].status == .reading)

        viewModel.removeBook(id: libroB.id)
        await viewModel.lastSave?.value
        #expect(storage.savedLists.last?.map(\.title) == ["A"])
    }

    @Test("Si el guardado falla, la app no se rompe y la lista se conserva")
    func failedSaveKeepsList() async {
        let viewModel = LibraryViewModel(storageProvider: FailingSaveStorage(), registry: PluginRegistry())
        await viewModel.loadBooks()

        viewModel.addBook(title: "Dune")
        await viewModel.lastSave?.value

        #expect(viewModel.books.last?.title == "Dune")
    }

    // MARK: - Avisos a los plugins (observador)

    @Test("Al borrar, avisa a los plugins de datos antes y después")
    func removeNotifiesPlugins() async {
        let registry = PluginRegistry()
        let espia = SpyDataPlugin()
        registry.register(espia)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libroA]), registry: registry)

        viewModel.removeBook(id: libroA.id)

        #expect(espia.events == ["va a borrar A", "borrado"])
    }
}

/// Un almacenamiento que carga bien y siempre falla al guardar.
private final class FailingSaveStorage: BookStorageProvider {
    func loadBooks() async throws -> [Book] { [] }
    func saveBooks(books: [Book]) async throws { throw SimulatedError() }
}
