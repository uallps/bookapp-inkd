#if Exportar
import SwiftUI

/// O4: sección «Exportar» debajo de la lista de libros. Recibe valores y acciones,
/// no el plugin.
struct ExportSection: View {
    @Binding var format: ExportFormat
    /// Resultado de la última exportación, si la ha habido.
    let message: String?
    let export: () -> Void

    var body: some View {
        Section(header: Text("Exportar")) {
            Picker("Formato", selection: $format) {
                ForEach(ExportFormat.allCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            Button("Exportar biblioteca", action: export)
            if let message {
                Text(message)
                    .inkdCaption()
            }
        }
    }
}

#Preview("Sin exportar") {
    Form { ExportSection(format: .constant(.csv), message: nil, export: {}) }
}

#Preview("Exportado") {
    Form {
        ExportSection(
            format: .constant(.markdown),
            message: "Guardados 5 libros en biblioteca.md (carpeta Documentos)",
            export: {})
    }
}
#endif
