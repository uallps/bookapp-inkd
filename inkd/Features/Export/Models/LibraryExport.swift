#if Exportar
import Foundation

/// O4 Exportar: el texto de la biblioteca en cada formato. Solo usa los datos del
/// núcleo (título, autor y estado), así que no depende de otras características.
enum ExportFormat: String, CaseIterable, Hashable {
    case csv = "CSV"
    case markdown = "Markdown"

    var filename: String {
        switch self {
        case .csv: return "biblioteca.csv"
        case .markdown: return "biblioteca.md"
        }
    }

    func text(for books: [Book]) -> String {
        switch self {
        case .csv:
            let rows = [["Título", "Autor", "Estado"]]
                + books.map { [$0.title, $0.author ?? "", $0.status.rawValue] }
            // La marca inicial (BOM) hace que Excel lea bien las tildes.
            return "\u{FEFF}" + rows.map { $0.map(Self.csvField).joined(separator: ",") }
                .joined(separator: "\r\n") + "\r\n"
        case .markdown:
            let rows = books.map {
                "| \(Self.markdownCell($0.title)) | \(Self.markdownCell($0.author ?? "")) | \($0.status.rawValue) |"
            }
            return (["# Mi biblioteca", "", "| Título | Autor | Estado |", "|---|---|---|"] + rows)
                .joined(separator: "\n") + "\n"
        }
    }

    /// Un campo CSV: entre comillas si tiene comas, comillas o saltos de línea
    /// (las comillas de dentro se doblan).
    static func csvField(_ value: String) -> String {
        guard value.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// Una celda de tabla Markdown: la barra se escapa y los saltos de línea se quitan.
    static func markdownCell(_ value: String) -> String {
        value.replacingOccurrences(of: "|", with: "\\|")
            .split(whereSeparator: \.isNewline)
            .joined(separator: " ")
    }
}
#endif
