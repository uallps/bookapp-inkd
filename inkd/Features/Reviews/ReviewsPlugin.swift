#if Valoraciones
import SwiftUI
import Observation

/// F4 Valoraciones y reseñas: datos personales por libro guardados en `reviews.json`.
@Observable
final class ReviewsPlugin: DataPlugin, ViewPlugin {
    let name = "Valoraciones y reseñas"

    private var drafts: [UUID: BookReviewDraft] = [:]

    @ObservationIgnored private let config: AppConfig
    private let data: PluginData<BookReview>

    init(config: AppConfig,
         storage: (any PluginStorageProvider<BookReview>)? = nil) {
        self.config = config
        data = PluginData(storage: storage ?? JSONPluginStorage(filename: "reviews.json"), sample: [
            BookEntry(
                bookID: Book.sampleSolitudeID,
                value: BookReview.make(rating: 5, text: "Una obra inolvidable.")!),
        ])
    }

    func load() async {
        await data.load()
    }

    var lastSave: _Concurrency.Task<Void, Never>? { data.lastSave }

    func review(for bookID: UUID) -> BookReview? {
        data[bookID]
    }

    func draft(for bookID: UUID) -> BookReviewDraft {
        drafts[bookID] ?? BookReviewDraft(review: review(for: bookID))
    }

    func setDraft(_ draft: BookReviewDraft, for bookID: UUID) {
        drafts[bookID] = draft
    }

    @discardableResult
    func saveReview(for bookID: UUID) -> Bool {
        guard let review = BookReview.make(
            rating: draft(for: bookID).rating,
            text: draft(for: bookID).text) else {
            return false
        }
        data[bookID] = review
        drafts[bookID] = nil
        return true
    }

    func deleteReview(for bookID: UUID) {
        data[bookID] = nil
        drafts[bookID] = nil
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        deleteReview(for: book.id)
    }

    // MARK: - ViewPlugin

    var isEnabled: Bool { config.showReviews }

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: review(for: book.id)?.summary)
    }

    func bookDetailView(for book: Book) -> some View {
        ReviewSection(
            draft: Binding(
                get: { self.draft(for: book.id) },
                set: { self.setDraft($0, for: book.id) }
            ),
            hasSavedReview: review(for: book.id) != nil,
            saveReview: { _ = self.saveReview(for: book.id) },
            deleteReview: { self.deleteReview(for: book.id) })
    }

    func settingsView() -> some View {
        Toggle("Mostrar valoraciones y reseñas", isOn: Binding(
            get: { self.config.showReviews },
            set: { self.config.showReviews = $0 }
        ))
    }
}
#endif
