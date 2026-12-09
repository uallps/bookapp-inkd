#if Prestamos
import SwiftUI
import Observation

/// O1 Préstamos: guarda los préstamos en `loans.json`; aporta el aviso de la fila,
/// la sección del detalle y su ajuste.
@Observable
final class LoansPlugin: DataPlugin, ViewPlugin {
    let name = "Préstamos"

    /// Lo que se está escribiendo en la sección de cada libro (no se guarda en disco).
    private var drafts: [UUID: LoanDraft] = [:]

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<Loan>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<Loan>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "loans.json"), sample: [
            BookEntry(bookID: Book.samplePrinceID,
                      value: Loan(person: "Lucía", date: Date(timeIntervalSince1970: 1_762_732_800))),  // 10 nov 2025
        ])
    }

    func load() async {
        await data.load()
    }

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    /// El préstamo de un libro, si está prestado.
    func loan(for bookID: UUID) -> Loan? {
        data[bookID]
    }

    /// Presta, cambia o devuelve (`nil`) un libro.
    func setLoan(_ loan: Loan?, for bookID: UUID) {
        data[bookID] = loan
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        data[book.id] = nil
        drafts[book.id] = nil
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showLoans }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: loan(for: book.id)?.summary, color: .inkdLoan)
    }

    func bookDetailView(for book: Book) -> some View {
        LoanSection(
            loan: Binding(
                get: { self.loan(for: book.id) },
                set: { self.setLoan($0, for: book.id) }
            ),
            draft: Binding(
                get: { self.drafts[book.id] ?? LoanDraft() },
                set: { self.drafts[book.id] = $0 }
            ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar préstamos", isOn: Binding(
            get: { self.config.showLoans },
            set: { self.config.showLoans = $0 }
        ))
    }
}
#endif
