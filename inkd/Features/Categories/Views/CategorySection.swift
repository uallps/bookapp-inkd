#if Categorias
import SwiftUI

/// F3: sección «Categoría» del detalle de un libro. Un solo campo de texto; vaciarlo
/// quita la categoría. Recibe el valor por `@Binding`, no el plugin, y no tiene estado
/// propio (en Windows una vista con estado dentro del detalle mide 0 de alto).
struct CategorySection: View {
    @Binding var category: String

    var body: some View {
        Section(header: Text("Categoría")) {
            TextField("Categoría (opcional)", text: $category)
            Text("Los libros con la misma categoría se pueden filtrar desde la biblioteca.")
                .inkdCaption()
        }
    }
}

#Preview("Sin categoría") {
    Form { CategorySection(category: .constant("")) }
}

#Preview("Con categoría") {
    Form { CategorySection(category: .constant("Fantasía")) }
}
#endif
