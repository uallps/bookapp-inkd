#if Colecciones
import SwiftUI

struct CollectionSection: View {
    let collections: [PersonalCollection]
    let isMember: (UUID) -> Bool
    @Binding var newName: String
    let createCollection: () -> Void
    let setMembership: (UUID, Bool) -> Void
    let removeCollection: (UUID) -> Void

    var body: some View {
        Section(header: Text("Colecciones")) {
            if collections.isEmpty {
                Text("Aún no hay colecciones.")
                    .inkdCaption()
            }
            ForEach(collections, id: \.id) { collection in
                HStack {
                    Toggle(collection.name, isOn: Binding(
                        get: { isMember(collection.id) },
                        set: { setMembership(collection.id, $0) }
                    ))
                    Button {
                        removeCollection(collection.id)
                    } label: { Text("Eliminar") }
                }
            }
            TextField("Nueva colección", text: $newName)
            Button("Crear colección", action: createCollection)
                .disabled(CollectionName.clean(newName) == nil)
        }
    }
}
#endif
