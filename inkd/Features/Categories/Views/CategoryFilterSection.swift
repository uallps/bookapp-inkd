#if Categorias
import SwiftUI

/// F3: el selector de categoría encima de la lista de libros.
struct CategoryFilterSection: View {
    let options: [CategoryFilter]
    @Binding var selection: CategoryFilter

    var body: some View {
        Section(header: Text("Filtrar por categoría")) {
            Picker("Categoría", selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(option.title).tag(option)
                }
            }
        }
    }
}
#endif
