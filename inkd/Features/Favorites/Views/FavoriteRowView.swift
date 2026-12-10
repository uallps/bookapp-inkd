#if Favoritos
import SwiftUI

/// Botón de favorito de una fila. La estrella rellena indica que el libro es favorito.
struct FavoriteRowView: View {
    let isFavorite: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            Label(
                isFavorite ? "Favorito" : "Marcar como favorito",
                systemImage: isFavorite ? "star.fill" : "star")
                .inkdCaption(color: isFavorite ? .inkdAccent : .secondary)
        }
        .buttonStyle(.plain)
    }
}

#Preview("Favorito") {
    FavoriteRowView(isFavorite: true, toggle: {})
        .padding()
}

#Preview("No favorito") {
    FavoriteRowView(isFavorite: false, toggle: {})
        .padding()
}
#endif
