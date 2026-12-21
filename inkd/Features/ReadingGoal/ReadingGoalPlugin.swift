#if ObjetivoAnual
import SwiftUI
import Observation

/// Original Objetivo anual: guarda en `reading-goal.json` la fecha en que cada libro pasó
/// a «Leído» y muestra debajo de la lista cuántos van este año frente a la meta. La meta
/// es un ajuste (`AppConfig.readingGoal`), no un dato de los libros.
@Observable
final class ReadingGoalPlugin: DataPlugin, LibraryActionPlugin {
    let name = "Objetivo anual"

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<Date>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<Date>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "reading-goal.json"))
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    /// Cuándo pasó un libro a «Leído», si está apuntado.
    func finishedAt(for bookID: UUID) -> Date? {
        data[bookID]
    }

    /// El objetivo del año de `now` con los libros leídos de la biblioteca.
    func goal(for books: [Book], now: Date = Date()) -> ReadingGoal {
        let dates = books.filter { $0.status == .read }.compactMap { data[$0.id] }
        return ReadingGoal(
            target: config.readingGoal,
            finishedDates: dates,
            year: Calendar.current.component(.year, from: now))
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
    }

    /// Al pasar a «Leído» apunta hoy; al salir de «Leído» quita la fecha. Se apunta
    /// aunque el ajuste esté apagado: el ajuste solo oculta la interfaz.
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {
        if book.status == .read {
            data[book.id] = Date()
        } else if oldStatus == .read {
            data[book.id] = nil
        }
    }

    // MARK: - LibraryActionPlugin

    var isEnabled: Bool { config.showReadingGoal }

    func libraryActionView(for books: [Book]) -> some View {
        ReadingGoalSection(goal: goal(for: books))
    }

    /// Dos filas en Ajustes: el interruptor y la meta.
    @ViewBuilder
    func actionSettingsView() -> some View {
        Toggle("Mostrar objetivo anual", isOn: Binding(
            get: { self.config.showReadingGoal },
            set: { self.config.showReadingGoal = $0 }
        ))
        Stepper("Meta anual: \(config.readingGoal) libros", value: Binding(
            get: { self.config.readingGoal },
            set: { self.config.readingGoal = $0 }
        ), in: 1...365)
    }
}
#endif
