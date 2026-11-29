import Foundation
import Testing
import SwiftUI
@testable import inkd

/// Core: el registro de plugins y los avisos del ViewModel (patrón observador).
/// Cada prueba usa su propio registro, no el de la app.
struct PluginRegistryTests {
    private func makeViewModel(_ registry: PluginRegistry) async -> LibraryViewModel {
        let viewModel = LibraryViewModel(storageProvider: MockStorageProvider(), registry: registry)
        await viewModel.loadBooks()
        return viewModel
    }

    @Test func registrarDosVecesElMismoPluginNoLoRepite() {
        let registry = PluginRegistry()
        let espia = SpyPlugin()
        registry.register(espia)
        registry.register(espia)
        #expect(registry.plugins.count == 1)
    }

    @Test func borrarUnLibroAvisaAntesYDespues() async {
        let registry = PluginRegistry()
        let espia = SpyPlugin()
        registry.register(espia)
        let viewModel = await makeViewModel(registry)

        viewModel.removeBook(id: viewModel.books[0].id)
        #expect(espia.avisos == ["va a borrar Libro de prueba 1", "borrado"])
    }

    @Test func borrarUnLibroQueNoExisteNoAvisa() async {
        let registry = PluginRegistry()
        let espia = SpyPlugin()
        registry.register(espia)
        let viewModel = await makeViewModel(registry)

        viewModel.removeBook(id: UUID())
        #expect(espia.avisos.isEmpty)
    }

    @Test func soloUnCambioDeEstadoAvisa() async {
        let registry = PluginRegistry()
        let espia = SpyPlugin()
        registry.register(espia)
        let viewModel = await makeViewModel(registry)
        var libro = viewModel.books[0]

        libro.title = "Otro título"
        viewModel.updateBook(libro)
        #expect(espia.avisos.isEmpty)

        viewModel.setStatus(id: libro.id, .reading)
        #expect(espia.avisos == ["Por leer → Leyendo"])
    }

    @Test func sinPluginsSeVenTodosLosLibrosYNoHayVistas() {
        let registry = PluginRegistry()
        let libros = [Book(title: "A")]
        #expect(registry.visibleBooks(libros).map(\.title) == ["A"])
        #expect(registry.bookRowViews(for: libros[0]).isEmpty)
        #expect(registry.settingsViews().isEmpty)
    }
}

private final class SpyPlugin: DataPlugin {
    let name = "Espía"
    var avisos: [String] = []

    func willDeleteBook(_ book: Book) { avisos.append("va a borrar \(book.title)") }
    func didDeleteBook(id: UUID) { avisos.append("borrado") }
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {
        avisos.append("\(oldStatus.rawValue) → \(book.status.rawValue)")
    }
}
