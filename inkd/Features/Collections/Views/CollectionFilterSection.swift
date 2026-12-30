#if Colecciones
import SwiftUI

struct CollectionFilterSection: View {
    let collections: [PersonalCollection]
    @Binding var selection: CollectionFilter

    var body: some View {
        Section(header: Text("Filtrar por colección")) {
            Picker("Colección", selection: $selection) {
                Text("Todas las colecciones").tag(CollectionFilter.all)
                ForEach(collections) { collection in
                    Text(collection.name).tag(CollectionFilter.collection(collection.id))
                }
            }
        }
    }
}
#endif
