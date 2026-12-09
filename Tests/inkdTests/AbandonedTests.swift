#if Abandonados
import Foundation
import Testing
@testable import inkd

/// O3 Abandonados: reglas, datos del plugin y reacción a los avisos.
struct AbandonedTests {
    private func makePlugin(_ storage: MockPluginStorage<Abandonment>? = nil) async -> AbandonedPlugin {
        let plugin = AbandonedPlugin(config: makeTestConfig(), storage: storage ?? MockPluginStorage())
        await plugin.load()
        return plugin
    }

    @Test func laPaginaYElMotivoSonOpcionales() {
        let vacio = Abandonment.make(page: "", reason: "   ")
        #expect(vacio.page == nil)
        #expect(vacio.summary == "Abandonado")
        #expect(Abandonment.make(page: "0", reason: "").page == nil)
        #expect(Abandonment.make(page: "abc", reason: "").page == nil)
    }

    @Test func elResumenDicePaginaYMotivo() {
        let abandono = Abandonment.make(page: " 120 ", reason: " no me enganchó ")
        #expect(abandono.summary == "Abandonado en la pág. 120: no me enganchó")
    }

    @Test func seGuardaEnElAlmacenamientoDelPlugin() async throws {
        let storage = MockPluginStorage<Abandonment>()
        let plugin = await makePlugin(storage)
        let id = UUID()
        plugin.setAbandonment(.make(page: "10", reason: "x"), for: id)
        await plugin.lastSave?.value
        #expect(try await storage.load().first?.value.page == 10)
    }

    @Test func alBorrarElLibroSeBorraElAbandono() async {
        let plugin = await makePlugin()
        let libro = Book(title: "A")
        plugin.setAbandonment(.make(page: "", reason: ""), for: libro.id)
        plugin.willDeleteBook(libro)
        #expect(plugin.abandonment(for: libro.id) == nil)
    }

    @Test(arguments: [ReadingStatus.reading, .read])
    func alRetomarOTerminarDejaDeEstarAbandonado(estado: ReadingStatus) async {
        let plugin = await makePlugin()
        var libro = Book(title: "A")
        plugin.setAbandonment(.make(page: "", reason: ""), for: libro.id)
        libro.status = estado
        plugin.bookDidChangeStatus(libro, from: .toRead)
        #expect(plugin.abandonment(for: libro.id) == nil)
    }

    @Test func volverAPorLeerNoQuitaElAbandono() async {
        let plugin = await makePlugin()
        let libro = Book(title: "A")
        plugin.setAbandonment(.make(page: "", reason: ""), for: libro.id)
        plugin.bookDidChangeStatus(libro, from: .reading)
        #expect(plugin.abandonment(for: libro.id) != nil)
    }

    // Prueba de integración: ViewModel + registro + plugin, juntos. Solo el almacenamiento es un espía.
    @Test("Al borrar un libro en la biblioteca, el plugin borra su abandono")
    func deletingBookDeletesItsAbandonment() async {
        let libro = Book(title: "Con datos")
        let plugin = await makePlugin()
        plugin.setAbandonment(.make(page: "10", reason: "x"), for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.abandonment(for: libro.id) == nil)
    }
}
#endif
