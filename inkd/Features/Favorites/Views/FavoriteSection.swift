#if Favoritos
import SwiftUI

/// Sección «Favoritos» del detalle de un libro: un interruptor para marcarlo o desmarcarlo.
/// Recibe el valor por `@Binding`, no el plugin, y no tiene estado propio.
struct FavoriteSection: View {
    @Binding var isFavorite: Bool

    var body: some View {
        Section(header: Text("Favoritos")) {
            Toggle("Favorito", isOn: $isFavorite)
            Text("Los favoritos se pueden mostrar solos con el filtro de la biblioteca.")
                .inkdCaption()
        }
    }
}

#Preview("Favorito") {
    Form { FavoriteSection(isFavorite: .constant(true)) }
}

#Preview("No favorito") {
    Form { FavoriteSection(isFavorite: .constant(false)) }
}
#endif
