#if Notas
import Foundation

/// F2: una anotación personal sobre un libro.
struct Note: Identifiable, Codable {
    var id = UUID()
    /// Nunca vacío (ver `Note.cleanText`).
    var text: String
    var kind: NoteKind = .note
    /// Página del libro a la que se refiere, si se indica.
    var page: Int?
    var createdAt = Date()
}

/// Tipo de anotación: una nota propia o una cita literal del libro.
enum NoteKind: String, CaseIterable, Codable {
    case note = "Nota"
    case quote = "Cita"
}

extension Note {
    /// El texto sin espacios sobrantes, o `nil` si queda vacío.
    static func cleanText(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// La página escrita en un campo de texto: un número positivo, o `nil` si no lo es.
    static func parsePage(_ text: String) -> Int? {
        guard let page = Int(text.trimmingCharacters(in: .whitespaces)), page > 0 else { return nil }
        return page
    }
}

/// Operaciones sobre las notas de un libro.
extension Array where Element == Note {
    /// Añade una nota. Si el texto está vacío no añade nada y devuelve `false`.
    @discardableResult
    mutating func addNote(text: String, kind: NoteKind = .note, page: Int? = nil) -> Bool {
        guard let text = Note.cleanText(text) else { return false }
        append(Note(text: text, kind: kind, page: page))
        return true
    }

    /// Sustituye la nota con el mismo id. Un texto vacío no se guarda: se conserva el anterior.
    mutating func updateNote(_ note: Note) {
        guard let index = firstIndex(where: { $0.id == note.id }) else { return }
        var note = note
        if Note.cleanText(note.text) == nil {
            note.text = self[index].text
        }
        self[index] = note
    }

    mutating func removeNote(id: UUID) {
        removeAll { $0.id == id }
    }

    /// Resumen para la fila de la biblioteca («2 notas · 1 cita»), o `nil` si no hay ninguna.
    var notesSummary: String? {
        let quotes = filter { $0.kind == .quote }.count
        let plain = count - quotes
        var parts: [String] = []
        if plain > 0 { parts.append(plain == 1 ? "1 nota" : "\(plain) notas") }
        if quotes > 0 { parts.append(quotes == 1 ? "1 cita" : "\(quotes) citas") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
#endif
