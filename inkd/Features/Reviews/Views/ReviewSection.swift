#if Valoraciones
import SwiftUI

/// F4: sección editable de puntuación y reseña en el detalle del libro.
struct ReviewSection: View {
    @Binding var draft: BookReviewDraft
    let hasSavedReview: Bool
    let saveReview: () -> Void
    let deleteReview: () -> Void

    var body: some View {
        Section(header: Text("Valoración y reseña")) {
            if !hasSavedReview {
                Text("Aún no has valorado este libro.")
                    .inkdCaption()
            }
            Picker("Puntuación", selection: $draft.rating) {
                Text("Selecciona una puntuación").tag(0)
                ForEach(1..<6, id: \.self) { rating in
                    Text("\(rating) · \(String(repeating: "★", count: rating))")
                        .tag(rating)
                }
            }
            Text("Reseña personal")
            TextEditor(text: $draft.text)
                .frame(minHeight: 100)
            Button(hasSavedReview ? "Guardar cambios" : "Guardar valoración", action: saveReview)
                .disabled(BookReview.make(rating: draft.rating, text: draft.text) == nil)
            if hasSavedReview {
                Button("Eliminar valoración", action: deleteReview)
            }
        }
    }
}

#Preview("Sin valoración") {
    Form {
        ReviewSection(
            draft: .constant(BookReviewDraft()),
            hasSavedReview: false,
            saveReview: {},
            deleteReview: {})
    }
}

#Preview("Con valoración") {
    Form {
        ReviewSection(
            draft: .constant(BookReviewDraft(
                review: BookReview.make(rating: 4, text: "Una lectura excelente.")!)),
            hasSavedReview: true,
            saveReview: {},
            deleteReview: {})
    }
}
#endif
