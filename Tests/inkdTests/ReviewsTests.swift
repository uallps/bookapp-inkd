#if Valoraciones
import Foundation
import Testing
@testable import inkd

/// F4 Valoraciones y reseñas: validación, almacenamiento y ciclo de vida por libro.
struct ReviewsTests {
    @Test func laPuntuacionAceptaSoloValoresDeUnoACincoYTextoNoVacio() {
        #expect(BookReview.make(rating: 1, text: "  Buena  ")?.text == "Buena")
        #expect(BookReview.make(rating: 5, text: "Excelente")?.rating == 5)
        #expect(BookReview.make(rating: 0, text: "Inválida") == nil)
        #expect(BookReview.make(rating: 6, text: "Inválida") == nil)
        #expect(BookReview.make(rating: 3, text: "  \n ") == nil)
    }

    @Test func lasEstrellasYElResumenRepresentanLaPuntuacion() {
        let review = BookReview.make(rating: 3, text: "Muy entretenido")!
        #expect(review.stars == "★★★☆☆")
        #expect(review.summary == "★★★☆☆ · Muy entretenido")
    }

    @Test func laDecodificacionRechazaPuntuacionesInvalidas() throws {
        let data = Data(#"{"rating":6,"text":"Texto"}"#.utf8)
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(BookReview.self, from: data)
        }
    }

    @Test func JSONGuardaYRecuperaLaValoracion() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let id = UUID()
        let review = BookReview.make(rating: 2, text: "Interesante")!
        let storage = JSONPluginStorage<BookReview>(filename: "reviews.json", directory: directory)

        try await storage.save([BookEntry(bookID: id, value: review)])
        let loaded = try await storage.load()

        #expect(loaded.first?.bookID == id)
        #expect(loaded.first?.value == review)
    }

    private func makePlugin(_ storage: MockPluginStorage<BookReview>? = nil) async -> ReviewsPlugin {
        let plugin = ReviewsPlugin(config: makeTestConfig(), storage: storage ?? MockPluginStorage())
        await plugin.load()
        return plugin
    }

    @Test func lasResenasSeAislanPorLibro() async {
        let plugin = await makePlugin()
        let a = Book(title: "A")
        let b = Book(title: "B")
        plugin.setDraft(BookReviewDraft(review: BookReview.make(rating: 4, text: "Muy buena")), for: a.id)

        #expect(plugin.saveReview(for: a.id))
        #expect(plugin.review(for: a.id)?.text == "Muy buena")
        #expect(plugin.review(for: b.id) == nil)
    }

    @Test func noGuardaUnBorradorIncompleto() async {
        let plugin = await makePlugin()
        let book = Book(title: "A")
        plugin.setDraft(BookReviewDraft(), for: book.id)

        #expect(plugin.saveReview(for: book.id) == false)
        #expect(plugin.review(for: book.id) == nil)
    }

    @Test func elAjusteActivaYDesactivaElPlugin() async {
        let config = makeTestConfig()
        let plugin = ReviewsPlugin(config: config, storage: MockPluginStorage())
        await plugin.load()

        #expect(plugin.isEnabled)
        config.showReviews = false
        #expect(plugin.isEnabled == false)
    }

    @Test func lasResenasSeGuardanEnElAlmacenamientoDelPlugin() async throws {
        let storage = MockPluginStorage<BookReview>()
        let plugin = await makePlugin(storage)
        let id = UUID()
        plugin.setDraft(BookReviewDraft(review: BookReview.make(rating: 5, text: "Magnífica")), for: id)

        #expect(plugin.saveReview(for: id))
        await plugin.lastSave?.value
        let saved = try await storage.load()

        #expect(saved.first?.bookID == id)
        #expect(saved.first?.value == BookReview.make(rating: 5, text: "Magnífica"))
    }

    @Test func borrarUnLibroEliminaSuResena() async {
        let plugin = await makePlugin()
        let book = Book(title: "A")
        plugin.setDraft(BookReviewDraft(review: BookReview.make(rating: 4, text: "Buena")), for: book.id)
        #expect(plugin.saveReview(for: book.id))

        plugin.willDeleteBook(book)

        #expect(plugin.review(for: book.id) == nil)
        #expect(plugin.draft(for: book.id).rating == 0)
    }

    @Test func borrarLaResenaLaQuitaDelAlmacenamiento() async {
        let plugin = await makePlugin()
        let book = Book(title: "A")
        plugin.setDraft(BookReviewDraft(review: BookReview.make(rating: 4, text: "Buena")), for: book.id)
        #expect(plugin.saveReview(for: book.id))

        plugin.deleteReview(for: book.id)

        #expect(plugin.review(for: book.id) == nil)
    }

    @Test func alBorrarUnLibroDesdeLaBibliotecaElPluginBorraSuResena() async {
        let book = Book(title: "Con reseña")
        let plugin = await makePlugin()
        plugin.setDraft(BookReviewDraft(review: BookReview.make(rating: 5, text: "Excelente")), for: book.id)
        #expect(plugin.saveReview(for: book.id))
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [book]),
            registry: registry)

        viewModel.removeBook(id: book.id)

        #expect(plugin.review(for: book.id) == nil)
    }
}
#endif
