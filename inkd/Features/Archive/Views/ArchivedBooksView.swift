#if Archivados
import SwiftUI

/// Pantalla independiente con los libros archivados y su acción para devolverlos a
/// la lista principal. No modifica los libros ni su estado.
struct ArchivedBooksView: View {
    /// Se consulta desde `body` para observar los cambios del plugin. Desarchivar
    /// actualiza así la lista sin conservar una copia anterior.
    let books: () -> [Book]
    let unarchive: (UUID) -> Void

    private var archivedBooks: [Book] { books() }

    var body: some View {
        List {
            if archivedBooks.isEmpty {
                Text("No hay libros archivados.")
                    .inkdCaption()
            } else {
                ForEach(archivedBooks) { book in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(book.title)
                            if let author = book.author {
                                Text(author)
                                    .inkdCaption()
                            }
                            Text(book.status.rawValue)
                                .inkdCaption(color: book.status.color)
                        }
                        Spacer()
                        Button("Desarchivar") {
                            unarchive(book.id)
                        }
                    }
                }
            }
        }
        .navigationTitle("Archivados")
    }
}

#Preview("Con libros") {
    NavigationStack {
        ArchivedBooksView(
            books: { [MockStorageProvider.exampleBooks[1], MockStorageProvider.exampleBooks[2]] },
            unarchive: { _ in })
    }
}

#Preview("Vacía") {
    NavigationStack {
        ArchivedBooksView(books: { [] }, unarchive: { _ in })
    }
}
#endif
