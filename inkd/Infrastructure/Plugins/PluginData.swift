import Foundation
import Observation

/// El dato de una característica para un libro. No está en `Book`: se une a él por su id.
struct BookEntry<Value: Codable>: Codable {
    let bookID: UUID
    var value: Value
}

/// Dónde guarda un plugin sus datos. Mismo patrón que `BookStorageProvider`.
protocol PluginStorageProvider<Value> {
    associatedtype Value: Codable
    func load() async throws -> [BookEntry<Value>]
    func save(_ entries: [BookEntry<Value>]) async throws
}

/// Cada plugin guarda en su propio fichero JSON de la carpeta Documentos, también
/// cuando en Apple los libros van a SwiftData.
final class JSONPluginStorage<Value: Codable>: PluginStorageProvider {
    private let fileURL: URL

    /// Sin carpeta, usa Documentos. Las pruebas le pasan una carpeta temporal.
    init(filename: String, directory: URL? = nil) {
        let folder = directory
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = folder.appendingPathComponent(filename)
    }

    // El compilador de Swift 6.3 para Windows se cierra al generar el destructor aislado
    // en el hilo principal de una clase genérica. Estas tres no necesitan nada al
    // destruirse, así que lo declaran no aislado.
    nonisolated deinit {}

    func load() async throws -> [BookEntry<Value>] {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode([BookEntry<Value>].self, from: data)
    }

    func save(_ entries: [BookEntry<Value>]) async throws {
        let data = try JSONEncoder().encode(entries)
        // La carpeta Documentos no existe en todos los sistemas (por ejemplo, un Linux mínimo).
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL)
    }
}

/// En memoria, para las pruebas: no escribe nada en disco.
final class MockPluginStorage<Value: Codable>: PluginStorageProvider {
    private var entries: [BookEntry<Value>]

    init(_ entries: [BookEntry<Value>] = []) {
        self.entries = entries
    }

    nonisolated deinit {}  // ver `JSONPluginStorage`

    func load() async throws -> [BookEntry<Value>] { entries }
    func save(_ entries: [BookEntry<Value>]) async throws { self.entries = entries }
}

/// Los datos de un plugin: un valor por libro, que se carga al crearlo y se guarda
/// con cada cambio. Cada plugin tiene el suyo (composición, no herencia).
@Observable
final class PluginData<Value: Codable> {
    private(set) var entries: [BookEntry<Value>] {
        didSet { save() }
    }

    @ObservationIgnored private let storage: any PluginStorageProvider<Value>
    @ObservationIgnored private var loaded = false

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    @ObservationIgnored private(set) var lastSave: _Concurrency.Task<Void, Never>?

    /// `sample`: los datos de los libros de ejemplo, que se quedan si aún no hay fichero.
    init(storage: any PluginStorageProvider<Value>, sample: [BookEntry<Value>] = []) {
        self.storage = storage
        entries = sample
        _Concurrency.Task { await load() }
    }

    nonisolated deinit {}  // ver `JSONPluginStorage`

    /// Carga lo guardado, solo la primera vez que se llama.
    func load() async {
        guard !loaded else { return }
        loaded = true
        do {
            entries = try await storage.load()
        } catch {
            print("No se han cargado datos de un plugin: \(error)")
        }
    }

    /// El dato de un libro, si tiene. Asignar `nil` lo borra.
    subscript(bookID: UUID) -> Value? {
        get { entries.first { $0.bookID == bookID }?.value }
        set {
            var updated = entries
            if let index = updated.firstIndex(where: { $0.bookID == bookID }) {
                if let newValue {
                    updated[index].value = newValue
                } else {
                    updated.remove(at: index)
                }
            } else if let newValue {
                updated.append(BookEntry(bookID: bookID, value: newValue))
            } else {
                return  // no había nada que borrar: no se guarda
            }
            entries = updated  // un solo cambio: se guarda una vez
        }
    }

    private func save() {
        let entries = entries
        lastSave = _Concurrency.Task {
            do {
                try await storage.save(entries)
            } catch {
                print("No se han guardado los datos de un plugin: \(error)")
            }
        }
    }
}
