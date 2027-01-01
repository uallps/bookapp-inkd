#if Edicion
import SwiftUI

/// Original Formato y edición: el selector de formato encima de la lista de libros.
struct EditionFilterSection: View {
    @Binding var selection: EditionFilter

    var body: some View {
        Section(header: Text("Filtrar por formato")) {
            Picker("Formato", selection: $selection) {
                ForEach(EditionFilter.options, id: \.self) { option in
                    Text(option.title).tag(option)
                }
            }
        }
    }
}

#Preview("Todos") {
    Form { EditionFilterSection(selection: .constant(.all)) }
}

#Preview("Solo ebooks") {
    Form { EditionFilterSection(selection: .constant(.format(.ebook))) }
}
#endif
