#if Estadisticas
import SwiftUI

/// F5 Estadísticas: total de libros y recuento por estado de lectura.
/// No tiene datos propios: calcula sus cifras con los libros de la biblioteca.
final class StatisticsPlugin: LibraryActionPlugin {
    let name = "Estadísticas"

    private let config: AppConfig

    init(config: AppConfig) {
        self.config = config
    }

    /// Las cifras de una biblioteca, para poder probar la lógica sin construir la vista.
    func statistics(for books: [Book]) -> LibraryStatistics {
        LibraryStatistics(books: books)
    }

    // MARK: - LibraryActionPlugin

    var isEnabled: Bool { config.showStatistics }

    func libraryActionView(for books: [Book]) -> some View {
        StatisticsSection(statistics: statistics(for: books))
    }

    func actionSettingsView() -> some View {
        Toggle("Mostrar estadísticas", isOn: Binding(
            get: { self.config.showStatistics },
            set: { self.config.showStatistics = $0 }
        ))
    }
}
#endif
