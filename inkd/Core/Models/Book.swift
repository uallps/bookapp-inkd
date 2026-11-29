import Foundation

/// Un libro de la biblioteca. Codable: se puede guardar y leer en JSON.
/// Solo tiene los datos del núcleo: lo de cada característica lo guarda su plugin
/// (`inkd/Features/`) y lo une al libro por el `id`.
struct Book: Identifiable, Codable {
    var id = UUID()
    /// Nunca vacío: el ViewModel no guarda un libro sin título (ver `Book.cleanTitle`).
    var title: String
    var author: String?
    var status: ReadingStatus = .toRead
}

extension Book {
    /// Lee un libro aunque falten campos (un JSON anterior): lo que no está toma su
    /// valor por defecto. Solo el título es obligatorio; los campos de más se ignoran.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        author = try container.decodeIfPresent(String.self, forKey: .author)
        status = try container.decodeIfPresent(ReadingStatus.self, forKey: .status) ?? .toRead
    }

    /// El título sin espacios al principio ni al final, o `nil` si queda vacío.
    /// Es la regla del núcleo «título no vacío», en un solo sitio.
    static func cleanTitle(_ title: String) -> String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// El autor es opcional: un texto vacío (o solo espacios) significa «sin autor».
    static func cleanAuthor(_ author: String?) -> String? {
        guard let author, !author.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return author
    }
}

/// Ids fijos de los libros de ejemplo, para que cada plugin pueda traer sus datos de
/// muestra y sigan unidos al mismo libro al volver a abrir la app.
extension Book {
    static let sampleSolitudeID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    static let sampleWindID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
    static let samplePrinceID = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!

    static let samples = [
        Book(id: sampleSolitudeID, title: "Cien años de soledad", author: "Gabriel García Márquez", status: .read),
        Book(id: sampleWindID, title: "El nombre del viento", author: "Patrick Rothfuss", status: .reading),
        Book(id: samplePrinceID, title: "El principito", author: "Antoine de Saint-Exupéry"),
    ]
}
