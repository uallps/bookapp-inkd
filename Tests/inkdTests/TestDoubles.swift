import Foundation
@testable import inkd

// Dobles de prueba: objetos que ocupan el lugar de una dependencia de verdad (el disco, los
// ajustes, un plugin...) para que la prueba controle lo que pasa y lo revise.

/// Un fallo inventado, para probar qué hace el código cuando algo va mal.
struct SimulatedError: Error {}

/// Espía de almacenamiento: devuelve los libros que le digamos, apunta cada guardado y,
/// si se le pide, falla al cargar. El ViewModel solo conoce el protocolo: no nota la diferencia.
final class SpyBookStorageProvider: BookStorageProvider {
    var booksToLoad: [Book]
    var failsOnLoad = false
    /// Cada lista que le han mandado guardar, en orden.
    private(set) var savedLists: [[Book]] = []

    init(booksToLoad: [Book] = []) {
        self.booksToLoad = booksToLoad
    }

    func loadBooks() async throws -> [Book] {
        if failsOnLoad { throw SimulatedError() }
        return booksToLoad
    }

    func saveBooks(books: [Book]) async throws {
        savedLists.append(books)
    }
}

/// Espía de plugin de datos: apunta los avisos del registro, en orden.
final class SpyDataPlugin: DataPlugin {
    let name = "Espía"
    private(set) var events: [String] = []

    func willDeleteBook(_ book: Book) { events.append("va a borrar \(book.title)") }
    func didDeleteBook(id: UUID) { events.append("borrado") }
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {
        events.append("\(oldStatus.rawValue) → \(book.status.rawValue)")
    }
}

/// Crea el ViewModel con un espía y un registro propio, y espera a que cargue.
/// Así la carga no llega a mitad de la prueba.
func makeViewModel(storage: SpyBookStorageProvider, registry: PluginRegistry) async -> LibraryViewModel {
    let viewModel = LibraryViewModel(storageProvider: storage, registry: registry)
    await viewModel.loadBooks()
    return viewModel
}

/// Una carpeta temporal nueva y vacía. Cada prueba usa la suya y la borra al terminar.
func makeTemporaryDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("inkdTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
}

/// Una configuración con unos ajustes propios y vacíos, no los de la app de verdad.
/// Solo se lee: las pruebas que cambian un ajuste usan `AppConfigTests`, que limpia al terminar.
func makeTestConfig() -> AppConfig {
    let suite = "inkdTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return AppConfig(defaults: defaults)
}

/// Almacenamiento de plugin que siempre falla al cargar, como si aún no hubiera fichero.
final class FailingPluginStorage<Value: Codable>: PluginStorageProvider {
    func load() async throws -> [BookEntry<Value>] { throw SimulatedError() }
    func save(_ entries: [BookEntry<Value>]) async throws {}
    nonisolated deinit {}
}
