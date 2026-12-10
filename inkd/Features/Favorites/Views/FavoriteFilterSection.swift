#if Favoritos
import SwiftUI

/// El filtro de favoritos encima de la lista de libros.
struct FavoriteFilterSection: View {
    @Binding var onlyFavorites: Bool

    var body: some View {
        Section(header: Text("Filtrar por favoritos")) {
            Toggle("Solo favoritos", isOn: $onlyFavorites)
        }
    }
}

#Preview("Todos") {
    Form { FavoriteFilterSection(onlyFavorites: .constant(false)) }
}

#Preview("Solo favoritos") {
    Form { FavoriteFilterSection(onlyFavorites: .constant(true)) }
}
#endif
