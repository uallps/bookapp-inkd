#if Notas
import Foundation
import Testing
@testable import inkd

/// F2 Notas y citas: alta, edición, borrado, resumen y vínculo con el libro.
/// Solo se compilan con el trait `Notas` (swift test --traits Notas).
struct NotesTests {
    // MARK: - Reglas de Note

    @Test func cleanTextQuitaEspaciosYRechazaVacio() {
        #expect(Note.cleanText("  hola ") == "hola")
        #expect(Note.cleanText("") == nil)
        #expect(Note.cleanText("  \n ") == nil)
    }

    @Test func parsePageSoloAceptaNumerosPositivos() {
        #expect(Note.parsePage("12") == 12)
        #expect(Note.parsePage(" 7 ") == 7)
        #expect(Note.parsePage("0") == nil)
        #expect(Note.parsePage("-3") == nil)
        #expect(Note.parsePage("abc") == nil)
        #expect(Note.parsePage("") == nil)
    }

    // MARK: - Alta

    @Test func añadirUnaNotaGuardaTextoTipoYPagina() {
        var notas: [Note] = []
        let añadida = notas.addNote(text: "Muy buena", page: 42)
        #expect(añadida)
        #expect(notas.count == 1)
        #expect(notas[0].text == "Muy buena")
        #expect(notas[0].kind == .note)
        #expect(notas[0].page == 42)
    }

    @Test func añadirUnaCita() {
        var notas: [Note] = []
        notas.addNote(text: "El miedo es el asesino de la mente", kind: .quote)
        #expect(notas[0].kind == .quote)
    }

    @Test func añadirNotaVaciaNoAgregaNada() {
        var notas: [Note] = []
        let añadida = notas.addNote(text: "   ")
        #expect(añadida == false)
        #expect(notas.isEmpty)
    }

    // MARK: - Edición

    @Test func editarUnaNotaCambiaSuTexto() {
        var notas: [Note] = []
        notas.addNote(text: "Antes")
        var nota = notas[0]
        nota.text = "Después"
        notas.updateNote(nota)
        #expect(notas[0].text == "Después")
    }

    @Test func editarConTextoVacioConservaElAnterior() {
        var notas: [Note] = []
        notas.addNote(text: "Antes")
        var nota = notas[0]
        nota.text = "  "
        notas.updateNote(nota)
        #expect(notas[0].text == "Antes")
    }

    @Test func editarUnaNotaQueNoExisteNoHaceNada() {
        var notas: [Note] = []
        notas.updateNote(Note(text: "Fantasma"))
        #expect(notas.isEmpty)
    }

    // MARK: - Borrado

    @Test func borrarQuitaSoloEsaNota() {
        var notas: [Note] = []
        notas.addNote(text: "Una")
        notas.addNote(text: "Dos")
        notas.removeNote(id: notas[0].id)
        #expect(notas.map(\.text) == ["Dos"])
    }

    // MARK: - Resumen de la fila

    @Test func sinNotasNoHayResumen() {
        #expect([Note]().notesSummary == nil)
    }

    @Test func resumenEnSingularYPlural() {
        var notas: [Note] = []
        notas.addNote(text: "a")
        #expect(notas.notesSummary == "1 nota")
        notas.addNote(text: "b")
        #expect(notas.notesSummary == "2 notas")
        notas.addNote(text: "c", kind: .quote)
        #expect(notas.notesSummary == "2 notas · 1 cita")
        notas.addNote(text: "d", kind: .quote)
        #expect(notas.notesSummary == "2 notas · 2 citas")
    }

    @Test func resumenSoloDeCitas() {
        var notas: [Note] = []
        notas.addNote(text: "a", kind: .quote)
        #expect(notas.notesSummary == "1 cita")
    }

    // MARK: - Plugin

    private func makePlugin(_ storage: MockPluginStorage<[Note]>? = nil) async -> NotesPlugin {
        let plugin = NotesPlugin(config: makeTestConfig(), storage: storage ?? MockPluginStorage())
        await plugin.load()
        return plugin
    }

    @Test func lasNotasDeUnLibroNoAparecenEnOtro() async {
        let plugin = await makePlugin()
        let a = Book(title: "A"), b = Book(title: "B")
        plugin.setNotes([Note(text: "Solo de A")], for: a.id)
        #expect(plugin.notes(for: a.id).map(\.text) == ["Solo de A"])
        #expect(plugin.notes(for: b.id).isEmpty)
    }

    @Test func lasNotasSeGuardanEnElAlmacenamientoDelPlugin() async throws {
        let storage = MockPluginStorage<[Note]>()
        let plugin = await makePlugin(storage)
        let id = UUID()
        plugin.setNotes([Note(text: "Cita", kind: .quote, page: 5)], for: id)
        await plugin.lastSave?.value
        let guardadas = try await storage.load()
        #expect(guardadas.first?.bookID == id)
        #expect(guardadas.first?.value.first?.page == 5)
    }

    @Test func alBorrarElLibroSeBorranSusNotas() async {
        let plugin = await makePlugin()
        let libro = Book(title: "A")
        plugin.setNotes([Note(text: "x")], for: libro.id)
        plugin.willDeleteBook(libro)
        #expect(plugin.notes(for: libro.id).isEmpty)
    }

    // Prueba de integración: ViewModel + registro + plugin, juntos. Solo el almacenamiento es un espía.
    @Test("Al borrar un libro en la biblioteca, el plugin borra sus notas")
    func deletingBookDeletesItsNotes() async {
        let libro = Book(title: "Con datos")
        let plugin = await makePlugin()
        plugin.setNotes([Note(text: "x")], for: libro.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [libro]), registry: registry)

        viewModel.removeBook(id: libro.id)

        #expect(plugin.notes(for: libro.id).isEmpty)
    }

    @Test("Sin fichero guardado, el plugin trae las notas de los libros de ejemplo")
    func withoutFileKeepsSampleNotes() async {
        let plugin = NotesPlugin(config: makeTestConfig(), storage: FailingPluginStorage())
        await plugin.load()
        #expect(plugin.notes(for: Book.sampleSolitudeID).count == 1)
    }
}
#endif
