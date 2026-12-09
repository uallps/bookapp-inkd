#if Exportar
import Foundation
import Testing
@testable import inkd

/// O4 Exportar: formato CSV y Markdown y escritura del fichero (en una carpeta temporal).
struct ExportTests {
    private let libros = [
        Book(title: "Dune", author: "Frank Herbert", status: .reading),
        Book(title: "Emma, \"anotada\""),
    ]

    @Test func csvConCabeceraYUnaFilaPorLibro() {
        let texto = ExportFormat.csv.text(for: libros)
        #expect(texto == "\u{FEFF}Título,Autor,Estado\r\nDune,Frank Herbert,Leyendo\r\n\"Emma, \"\"anotada\"\"\",,Por leer\r\n")
    }

    @Test func markdownEscapaLaBarraYQuitaSaltos() {
        #expect(ExportFormat.markdownCell("A | B\nC") == "A \\| B C")
        let texto = ExportFormat.markdown.text(for: libros)
        #expect(texto.contains("| Dune | Frank Herbert | Leyendo |"))
    }

    @Test func unaBibliotecaVaciaSoloTieneCabecera() {
        #expect(ExportFormat.csv.text(for: []) == "\u{FEFF}Título,Autor,Estado\r\n")
    }

    @Test func exportarEscribeElFicheroDelFormatoElegido() throws {
        let carpeta = FileManager.default.temporaryDirectory
            .appendingPathComponent("inkd-export-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: carpeta) }
        let plugin = ExportPlugin(config: makeTestConfig(), directory: carpeta)
        plugin.format = .markdown
        plugin.export(libros)

        let texto = try String(contentsOf: carpeta.appendingPathComponent("biblioteca.md"), encoding: .utf8)
        #expect(texto.hasPrefix("# Mi biblioteca"))
        #expect(plugin.message == "Guardados 2 libros en biblioteca.md (carpeta Documentos)")
    }

    @Test func elRegistroOfreceLaAccionYSuAjuste() {
        let registry = PluginRegistry()
        registry.register(ExportPlugin(config: makeTestConfig(), directory: FileManager.default.temporaryDirectory))
        #expect(registry.settingsViews().map(\.id) == ["Exportar biblioteca"])
        #expect(registry.bookRowViews(for: libros[0]).isEmpty)
    }
}
#endif
