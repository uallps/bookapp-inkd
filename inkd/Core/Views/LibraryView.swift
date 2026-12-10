import SwiftUI

/// La biblioteca: formulario de alta arriba y la lista de libros debajo.
struct LibraryView: View {
    @State private var viewModel: LibraryViewModel
    /// Lo que se escribe en el formulario de alta, antes de añadir el libro.
    @State private var newTitle = ""
    @State private var newAuthor = ""

    /// Quien crea la biblioteca decide dónde se guardan los libros.
    init(storageProvider: BookStorageProvider = JSONStorageProvider()) {
        _viewModel = State(wrappedValue: LibraryViewModel(storageProvider: storageProvider))
    }

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Nuevo libro")) {
                    TextField("Título", text: $newTitle)
                    TextField("Autor (opcional)", text: $newAuthor)
                    Button("Añadir libro") {
                        addBook()
                    }
                    .disabled(Book.cleanTitle(newTitle) == nil)
                }
                // Los controles de los plugins que filtran la biblioteca.
                ForEach(PluginRegistry.shared.libraryFilterViews(for: viewModel.books)) { pluginView in
                    pluginView.view
                }
                Section(header: Text("Mis libros")) {
                    ForEach(visibleBooks) { book in
                        bookRow(book: book)
                    }
                    if visibleBooks.isEmpty && !viewModel.books.isEmpty {
                        Text("No hay libros con este filtro.")
                            .inkdCaption()
                    }
                }
                // Las acciones de los plugins sobre la biblioteca entera.
                ForEach(PluginRegistry.shared.libraryActionViews(for: viewModel.books)) { pluginView in
                    pluginView.view
                }
            }
            .navigationTitle("Biblioteca")
        }
    }

    /// Los libros que se muestran: los que pasan los filtros de los plugins.
    private var visibleBooks: [Book] {
        PluginRegistry.shared.visibleBooks(viewModel.books)
    }

    /// Da de alta el libro del formulario y lo vacía. El ViewModel vuelve a comprobar el título.
    private func addBook() {
        if viewModel.addBook(title: newTitle, author: newAuthor) {
            newTitle = ""
            newAuthor = ""
        }
    }

    /// Una fila: enlace al detalle del libro, con menú contextual para borrarlo.
    private func bookRow(book: Book) -> some View {
        NavigationLink(destination: BookDetailView(book: binding(for: book))) {
            BookRowView(
                book: book,
                advanceStatus: { viewModel.advanceStatus(id: book.id) }
            )
            .contextMenu {
                Button("Eliminar libro") {
                    viewModel.removeBook(id: book.id)
                }
            }
        }
    }

    /// Un enlace (Binding) para que el detalle edite el libro. No toca los datos:
    /// leer y escribir se traducen a métodos del ViewModel (que valida el título).
    private func binding(for book: Book) -> Binding<Book> {
        Binding(
            get: { viewModel.book(id: book.id) ?? book },
            set: { viewModel.updateBook($0) }
        )
    }
}

// Vistas previas: el lienzo de Xcode las dibuja sin ejecutar la app. Usan libros en memoria
// y no tocan books.json. En Linux y Windows solo se comprueba que compilan.
#Preview("Con libros") {
    LibraryView(storageProvider: MockStorageProvider(books: MockStorageProvider.exampleBooks))
}

#Preview("Vacía") {
    LibraryView(storageProvider: MockStorageProvider(books: []))
}
