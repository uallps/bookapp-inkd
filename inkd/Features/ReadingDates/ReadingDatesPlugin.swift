#if FechasLectura
import SwiftUI
import Observation

/// O2 Fechas de lectura: guarda las fechas en `reading-dates.json` y las apunta cuando el
/// registro avisa de un cambio de estado. Aporta el resumen de la fila, la sección del
/// detalle y su ajuste.
@Observable
final class ReadingDatesPlugin: DataPlugin, ViewPlugin {
    let name = "Fechas de lectura"

    /// Estado de la sección de cada libro (no se guarda en disco).
    private var drafts: [UUID: ReadingDatesDraft] = [:]

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<ReadingDates>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<ReadingDates>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "reading-dates.json"), sample: [
            BookEntry(bookID: Book.sampleSolitudeID, value: ReadingDates(
                startedAt: Date(timeIntervalSince1970: 1_756_684_800),     // 1 sep 2025
                finishedAt: Date(timeIntervalSince1970: 1_760_486_400))),  // 15 oct 2025
            BookEntry(bookID: Book.sampleWindID, value: ReadingDates(
                startedAt: Date(timeIntervalSince1970: 1_761_955_200))),   // 1 nov 2025
        ])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    /// Las fechas de un libro (vacías si no tiene).
    func dates(for bookID: UUID) -> ReadingDates {
        data[bookID] ?? ReadingDates()
    }

    func setDates(_ dates: ReadingDates, for bookID: UUID) {
        data[bookID] = dates.isEmpty ? nil : dates
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
        drafts[book.id] = nil
    }

    /// Se apunta aunque el ajuste esté apagado: el ajuste solo oculta la interfaz.
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {
        var dates = dates(for: book.id)
        dates.update(to: book.status, from: oldStatus)
        setDates(dates, for: book.id)
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showReadingDates }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: dates(for: book.id).summary(for: book.status))
    }

    func bookDetailView(for book: Book) -> some View {
        ReadingDatesSection(
            dates: Binding(
                get: { self.dates(for: book.id) },
                set: { self.setDates($0, for: book.id) }
            ),
            draft: Binding(
                get: { self.drafts[book.id] ?? ReadingDatesDraft() },
                set: { self.drafts[book.id] = $0 }
            ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar fechas de lectura", isOn: Binding(
            get: { self.config.showReadingDates },
            set: { self.config.showReadingDates = $0 }
        ))
    }
}
#endif
