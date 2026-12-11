import Foundation
import Testing
@testable import inkd

/// Core: persistencia local en JSON. Escribe ficheros de verdad, pero en una carpeta
/// temporal que se borra al terminar: nunca en Documentos.
@Suite("Almacenamiento: JSONStorageProvider")
struct JSONStorageProviderTests {
    @Test("Lo que se guarda se vuelve a leer igual")
    func savedBooksCanBeLoaded() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let libro = Book(title: "Dune", author: "Frank Herbert", status: .reading)

        try await JSONStorageProvider(directory: directory).saveBooks(books: [libro, Book(title: "Emma")])
        // Otro proveedor sobre la misma carpeta: como al cerrar y abrir la app.
        let leidos = try await JSONStorageProvider(directory: directory).loadBooks()

        #expect(leidos.count == 2)
        #expect(leidos[0].id == libro.id)
        #expect(leidos[0].title == "Dune")
        #expect(leidos[0].author == "Frank Herbert")
        #expect(leidos[0].status == .reading)
        #expect(leidos[1].title == "Emma")
    }

    @Test("Guardar dos veces sobrescribe")
    func savingTwiceOverwrites() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let almacen = JSONStorageProvider(directory: directory)

        try await almacen.saveBooks(books: [Book(title: "Uno"), Book(title: "Dos")])
        try await almacen.saveBooks(books: [Book(title: "Solo")])

        #expect(try await almacen.loadBooks().map(\.title) == ["Solo"])
    }

    @Test("Si aún no hay fichero, cargar lanza un error")
    func loadingWithoutFileThrows() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        await #expect(throws: (any Error).self) {
            try await JSONStorageProvider(directory: directory).loadBooks()
        }
    }

    @Test("Si la carpeta no existe, guardar la crea")
    func savingCreatesFolder() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let missingFolder = directory.appendingPathComponent("Documentos")

        try await JSONStorageProvider(directory: missingFolder).saveBooks(books: [Book(title: "A")])

        #expect(FileManager.default.fileExists(atPath: missingFolder.appendingPathComponent("books.json").path))
    }

    @Test("Un fichero que no es JSON lanza un error")
    func brokenFileThrows() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try Data("esto no es json".utf8).write(to: directory.appendingPathComponent("books.json"))

        await #expect(throws: (any Error).self) {
            try await JSONStorageProvider(directory: directory).loadBooks()
        }
    }
}

/// El almacenamiento de los plugins: el mismo patrón, un fichero por plugin.
@Suite("Almacenamiento: JSONPluginStorage")
struct JSONPluginStorageTests {
    @Test("Lo que se guarda se vuelve a leer igual")
    func savedEntriesCanBeLoaded() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let id = UUID()

        try await JSONPluginStorage<String>(filename: "datos.json", directory: directory)
            .save([BookEntry(bookID: id, value: "Novela")])
        let leidas = try await JSONPluginStorage<String>(filename: "datos.json", directory: directory).load()

        #expect(leidas.count == 1)
        #expect(leidas[0].bookID == id)
        #expect(leidas[0].value == "Novela")
    }

    @Test("Si aún no hay fichero, cargar lanza un error")
    func loadingWithoutFileThrows() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        await #expect(throws: (any Error).self) {
            try await JSONPluginStorage<String>(filename: "datos.json", directory: directory).load()
        }
    }

    @Test("Cada fichero es independiente")
    func eachFileIsIndependent() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        try await JSONPluginStorage<String>(filename: "a.json", directory: directory)
            .save([BookEntry(bookID: UUID(), value: "A")])

        await #expect(throws: (any Error).self) {
            try await JSONPluginStorage<String>(filename: "b.json", directory: directory).load()
        }
    }
}
