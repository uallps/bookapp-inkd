#if Valoraciones
import Foundation

/// F4: valoración y reseña personal de un libro.
struct BookReview: Codable, Equatable {
    let rating: Int
    let text: String

    private init(rating: Int, text: String) {
        self.rating = rating
        self.text = text
    }

    /// Una reseña solo es válida con una puntuación de 1 a 5 y texto no vacío.
    static func make(rating: Int, text: String) -> BookReview? {
        guard (1...5).contains(rating), let text = cleanText(text) else { return nil }
        return BookReview(rating: rating, text: text)
    }

    static func cleanText(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var stars: String {
        String(repeating: "★", count: rating) + String(repeating: "☆", count: 5 - rating)
    }

    var summary: String {
        "\(stars) · \(text)"
    }

    private enum CodingKeys: String, CodingKey {
        case rating
        case text
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rating = try container.decode(Int.self, forKey: .rating)
        let text = try container.decode(String.self, forKey: .text)
        guard let review = Self.make(rating: rating, text: text) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rating,
                in: container,
                debugDescription: "La reseña necesita una puntuación de 1 a 5 y texto no vacío.")
        }
        self = review
    }
}

/// Campos editables de la reseña. El cero representa «sin puntuación seleccionada».
struct BookReviewDraft {
    var rating: Int
    var text: String

    init(review: BookReview? = nil) {
        rating = review?.rating ?? 0
        text = review?.text ?? ""
    }
}
#endif
