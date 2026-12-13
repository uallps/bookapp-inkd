#if Archivados
import SwiftUI

/// Sección «Archivar» del detalle de un libro. Recibe el valor por `@Binding`, no el
/// plugin, y no tiene estado propio.
struct ArchiveSection: View {
    @Binding var isArchived: Bool

    var body: some View {
        Section(header: Text("Archivar")) {
            if isArchived {
                Text("Este libro está archivado y no aparece en la biblioteca principal.")
                    .inkdCaption()
                Button("Desarchivar libro") {
                    isArchived = false
                }
            } else {
                Text("Archivarlo lo oculta de la biblioteca sin borrarlo ni cambiar su estado.")
                    .inkdCaption()
                Button("Archivar libro") {
                    isArchived = true
                }
            }
        }
    }
}

#Preview("Sin archivar") {
    Form { ArchiveSection(isArchived: .constant(false)) }
}

#Preview("Archivado") {
    Form { ArchiveSection(isArchived: .constant(true)) }
}
#endif
