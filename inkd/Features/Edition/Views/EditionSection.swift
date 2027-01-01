#if Edicion
import SwiftUI

/// Original Formato y edición: sección del detalle de un libro con el formato, la editorial
/// y el idioma. Recibe los datos por `@Binding`, no el plugin, y no tiene estado propio
/// (en Windows una vista con estado dentro del detalle mide 0 de alto).
struct EditionSection: View {
    @Binding var edition: BookEdition

    var body: some View {
        Section(header: Text("Formato y edición")) {
            // Las etiquetas son opcionales (`BookFormat?`) para poder elegir «Sin indicar».
            Picker("Formato", selection: $edition.format) {
                Text("Sin indicar").tag(BookFormat?.none)
                ForEach(BookFormat.allCases, id: \.self) { format in
                    Text(format.title).tag(BookFormat?.some(format))
                }
            }
            TextField("Editorial (opcional)", text: $edition.publisher)
            TextField("Idioma (opcional)", text: $edition.language)
        }
    }
}

#Preview("Sin datos") {
    Form { EditionSection(edition: .constant(BookEdition())) }
}

#Preview("Con datos") {
    Form {
        EditionSection(edition: .constant(
            BookEdition(format: .audiobook, publisher: "Minotauro", language: "Español")))
    }
}
#endif
