#if Abandonados
import SwiftUI
import Observation

/// O3 Abandonados (DNF): guarda los libros dejados a medias en `abandoned.json`; aporta
/// el aviso de la fila, la sección del detalle y su ajuste.
@Observable
final class AbandonedPlugin: DataPlugin, ViewPlugin {
    let name = "Abandonados"

    /// Lo que se está escribiendo en la sección de cada libro (no se guarda en disco).
    private var drafts: [UUID: AbandonmentDraft] = [:]

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<Abandonment>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<Abandonment>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "abandoned.json"))
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    /// El abandono de un libro, si está abandonado.
    func abandonment(for bookID: UUID) -> Abandonment? {
        data[bookID]
    }

    /// Marca como abandonado o, con `nil`, retoma el libro.
    func setAbandonment(_ abandonment: Abandonment?, for bookID: UUID) {
        data[bookID] = abandonment
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
        drafts[book.id] = nil
    }

    /// Si se vuelve a leer o se termina, deja de estar abandonado.
    func bookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {
        if book.status == .reading || book.status == .read {
            data[book.id] = nil
        }
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showAbandoned }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: abandonment(for: book.id)?.summary, color: .inkdAbandoned)
    }

    func bookDetailView(for book: Book) -> some View {
        AbandonmentSection(
            abandonment: Binding(
                get: { self.abandonment(for: book.id) },
                set: { self.setAbandonment($0, for: book.id) }
            ),
            draft: Binding(
                get: { self.drafts[book.id] ?? AbandonmentDraft() },
                set: { self.drafts[book.id] = $0 }
            ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar abandonados", isOn: Binding(
            get: { self.config.showAbandoned },
            set: { self.config.showAbandoned = $0 }
        ))
    }
}
#endif
