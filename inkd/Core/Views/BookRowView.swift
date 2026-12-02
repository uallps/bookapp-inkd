import SwiftUI

/// Fila de un libro. No conoce el ViewModel ni los plugins: recibe el libro y la acción,
/// y muestra debajo lo que le dé el registro para ese libro.
struct BookRowView: View {
    let book: Book
    /// Pasa al estado siguiente (Por leer → Leyendo → Leído).
    let advanceStatus: () -> Void

    var body: some View {
        HStack {
            Button(action: advanceStatus) {
                Image(systemName: book.status.systemImage)
                    .foregroundColor(book.status.color)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading) {
                Text(book.title)
                if let author = book.author {
                    Text(author)
                        .inkdCaption()
                }
                Text(book.status.rawValue)
                    .inkdCaption(color: book.status.color)
                ForEach(PluginRegistry.shared.bookRowViews(for: book)) { pluginView in
                    pluginView.view
                }
            }
        }
    }
}
