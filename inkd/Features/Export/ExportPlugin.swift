#if Exportar
import SwiftUI
import Observation

/// O4 Exportar: guarda la biblioteca en CSV o Markdown en la carpeta Documentos.
/// No tiene datos propios.
@Observable
final class ExportPlugin: LibraryActionPlugin {
    let name = "Exportar biblioteca"

    var format: ExportFormat = .csv
    /// Resultado de la última exportación.
    private(set) var message: String?

    @ObservationIgnored private let config: AppConfig
    @ObservationIgnored private let directory: URL

    /// `directory`: dónde se escribe (por defecto, Documentos; las pruebas usan una temporal).
    init(config: AppConfig, directory: URL? = nil) {
        self.config = config
        self.directory = directory
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    /// Escribe el fichero (sustituye el anterior) y apunta el resultado.
    func export(_ books: [Book]) {
        let url = directory.appendingPathComponent(format.filename)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data(format.text(for: books).utf8).write(to: url)
            let count = books.count == 1 ? "1 libro" : "\(books.count) libros"
            message = "Guardados \(count) en \(format.filename) (carpeta Documentos)"
        } catch {
            message = "No se ha podido exportar: \(error.localizedDescription)"
        }
    }

    // MARK: - LibraryActionPlugin

    var isEnabled: Bool { config.showExport }

    func libraryActionView(for books: [Book]) -> some View {
        ExportSection(
            format: Binding(
                get: { self.format },
                set: { self.format = $0 }
            ),
            message: message,
            export: { self.export(books) })
    }

    func actionSettingsView() -> some View {
        Toggle("Mostrar exportación", isOn: Binding(
            get: { self.config.showExport },
            set: { self.config.showExport = $0 }
        ))
    }
}
#endif
