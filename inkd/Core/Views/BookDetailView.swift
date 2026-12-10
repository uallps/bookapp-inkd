import SwiftUI

/// Detalle de un libro. Recibe un enlace (@Binding) al libro de la biblioteca:
/// lo que se edita aquí cambia el libro del ViewModel, sin copias.
/// Debajo, las secciones que aporten los plugins.
struct BookDetailView: View {
    @Binding var book: Book

    /// Lo que hay escrito en el campo del título. Mientras sea válido se copia al libro;
    /// si se deja vacío, el libro conserva su título y se muestra un aviso.
    /// `nil` = aún no se ha tocado, el campo muestra el título del libro.
    @State private var titleDraft: String?

    var body: some View {
        Form {
            Section(header: Text("Libro")) {
                TextField("Título", text: titleText)
                if titleIsEmpty {
                    Text("El título no puede estar vacío")
                        .inkdCaption(color: .red)
                }
                TextField("Autor (opcional)", text: authorText)
                Picker("Estado", selection: $book.status) {
                    ForEach(ReadingStatus.allCases, id: \.self) { status in
                        Text(status.rawValue).tag(status)
                    }
                }
            }
            // Lo que añadan los plugins activos para este libro.
            ForEach(PluginRegistry.shared.bookDetailViews(for: book)) { pluginView in
                pluginView.view
            }
        }
        .navigationTitle(book.title)
    }

    private var titleIsEmpty: Bool {
        guard let titleDraft else { return false }
        return Book.cleanTitle(titleDraft) == nil
    }

    private var titleText: Binding<String> {
        Binding(
            get: { titleDraft ?? book.title },
            set: { newValue in
                titleDraft = newValue
                if Book.cleanTitle(newValue) != nil {
                    book.title = newValue
                }
            }
        )
    }

    /// El autor es opcional (`String?`) y el campo de texto necesita un `String`.
    private var authorText: Binding<String> {
        Binding(
            get: { book.author ?? "" },
            set: { book.author = $0 }
        )
    }
}

// `.constant` crea un Binding fijo: el detalle se ve, pero lo que se escribe no se guarda.
#Preview("Con autor") {
    NavigationStack {
        BookDetailView(book: .constant(MockStorageProvider.exampleBooks[1]))
    }
}

#Preview("Sin autor") {
    NavigationStack {
        BookDetailView(book: .constant(MockStorageProvider.exampleBooks[3]))
    }
}
