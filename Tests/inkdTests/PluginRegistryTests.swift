import Foundation
import Testing
import SwiftUI
@testable import inkd

/// Core: el registro de plugins y los avisos del ViewModel (patrón observador).
/// Cada prueba usa su propio registro, no el de la app.
@Suite("Registro de plugins: PluginRegistry")
struct PluginRegistryTests {
    private func loadedViewModel(_ registry: PluginRegistry, books: [Book] = [Book(title: "Libro")]) async
        -> LibraryViewModel
    {
        await makeViewModel(storage: SpyBookStorageProvider(booksToLoad: books), registry: registry)
    }

    @Test("Registrar dos veces el mismo plugin no lo repite")
    func registeringTwiceKeepsOne() {
        let registry = PluginRegistry()
        let espia = SpyDataPlugin()
        registry.register(espia)
        registry.register(espia)
        #expect(registry.plugins.count == 1)
    }

    @Test("Los plugins se guardan en el orden en que se registran")
    func pluginsKeepRegistrationOrder() {
        let registry = PluginRegistry()
        let primero = SpyDataPlugin()
        let segundo = SpyDataPlugin()
        registry.register(primero)
        registry.register(segundo)
        #expect(registry.plugins.count == 2)
        #expect(registry.plugins[0] === primero)
        #expect(registry.plugins[1] === segundo)
    }

    @Test("Borrar un libro avisa antes y después")
    func removeNotifiesBeforeAndAfter() async {
        let registry = PluginRegistry()
        let espia = SpyDataPlugin()
        registry.register(espia)
        let viewModel = await loadedViewModel(registry, books: [Book(title: "Dune")])

        viewModel.removeBook(id: viewModel.books[0].id)

        #expect(espia.events == ["va a borrar Dune", "borrado"])
    }

    @Test("Borrar un libro que no existe no avisa")
    func removingUnknownBookDoesNotNotify() async {
        let registry = PluginRegistry()
        let espia = SpyDataPlugin()
        registry.register(espia)
        let viewModel = await loadedViewModel(registry)

        viewModel.removeBook(id: UUID())

        #expect(espia.events.isEmpty)
    }

    @Test("Solo un cambio de estado avisa; editar el título no")
    func onlyStatusChangeNotifies() async {
        let registry = PluginRegistry()
        let espia = SpyDataPlugin()
        registry.register(espia)
        let viewModel = await loadedViewModel(registry)
        var libro = viewModel.books[0]

        libro.title = "Otro título"
        viewModel.updateBook(libro)
        #expect(espia.events.isEmpty)

        viewModel.setStatus(id: libro.id, .reading)
        #expect(espia.events == ["Por leer → Leyendo"])
    }

    @Test("Todos los plugins de datos reciben el aviso")
    func allDataPluginsAreNotified() async {
        let registry = PluginRegistry()
        let uno = SpyDataPlugin()
        let otro = SpyDataPlugin()
        registry.register(uno)
        registry.register(otro)
        let viewModel = await loadedViewModel(registry)

        viewModel.removeBook(id: viewModel.books[0].id)

        #expect(uno.events == otro.events)
        #expect(uno.events.count == 2)
    }

    @Test("Sin plugins se ven todos los libros y no hay vistas")
    func withoutPluginsNothingChanges() {
        let registry = PluginRegistry()
        let libros = [Book(title: "A")]
        #expect(registry.visibleBooks(libros).map(\.title) == ["A"])
        #expect(registry.bookRowViews(for: libros[0]).isEmpty)
        #expect(registry.bookDetailViews(for: libros[0]).isEmpty)
        #expect(registry.settingsViews().isEmpty)
        #expect(registry.libraryFilterViews(for: libros).isEmpty)
        #expect(registry.libraryActionViews(for: libros).isEmpty)
    }
}
