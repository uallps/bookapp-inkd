#if Archivo
import SwiftUI

/// Sección «Archivo» de la biblioteca: los libros archivados y su acción para
/// devolverlos a la lista principal. No modifica los libros ni su estado.
struct ArchivedBooksSection: View {
    let books: [Book]
    let unarchive: (UUID) -> Void

    var body: some View {
        Section(header: Text("Archivo")) {
            if books.isEmpty {
                Text("No hay libros archivados.")
                    .inkdCaption()
            } else {
                ForEach(books) { book in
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
    }
}

#Preview("Con libros") {
    List {
        ArchivedBooksSection(
            books: [MockStorageProvider.exampleBooks[1], MockStorageProvider.exampleBooks[2]],
            unarchive: { _ in })
    }
}

#Preview("Vacía") {
    List { ArchivedBooksSection(books: [], unarchive: { _ in }) }
}
#endif
