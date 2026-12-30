#if Colecciones
import SwiftUI
import Observation

@Observable
final class CollectionsPlugin: DataPlugin, ViewPlugin, LibraryFilterPlugin {
    let name = "Colecciones"

    var selectedFilter: CollectionFilter = .all
    var newCollectionName = ""
    private(set) var store = CollectionStore()
    private(set) var lastSave: _Concurrency.Task<Void, Never>?

    @ObservationIgnored private let config: AppConfig
    @ObservationIgnored private let storage: any CollectionStorageProvider
    @ObservationIgnored private var loaded = false

    init(config: AppConfig, storage: (any CollectionStorageProvider)? = nil) {
        self.config = config
        self.storage = storage ?? JSONCollectionStorage()
        _Concurrency.Task { await load() }
    }

    func load() async {
        guard !loaded else { return }
        loaded = true
        do {
            store = try await storage.loadCollections()
        } catch {
            print("No se han cargado las colecciones: \(error)")
        }
    }

    var isEnabled: Bool { config.showCollections }

    func createCollection(_ name: String) -> PersonalCollection? {
        guard let cleaned = CollectionName.clean(name) else { return nil }
        if store.collections.contains(where: {
            $0.name.caseInsensitiveCompare(cleaned) == .orderedSame
        }) {
            return nil
        }
        let collection = PersonalCollection(name: cleaned)
        store.collections.append(collection)
        save()
        newCollectionName = ""
        return collection
    }

    func removeCollection(id: UUID) {
        store.collections.removeAll { $0.id == id }
        store.memberships.removeValue(forKey: id)
        if case .collection(let selectedID) = selectedFilter, selectedID == id {
            selectedFilter = .all
        }
        save()
    }

    func renameCollection(id: UUID, to name: String) -> Bool {
        guard let cleaned = CollectionName.clean(name),
              let index = store.collections.firstIndex(where: { $0.id == id }),
              !store.collections.contains(where: {
                  $0.id != id && $0.name.caseInsensitiveCompare(cleaned) == .orderedSame
              }) else { return false }
        store.collections[index].name = cleaned
        save()
        return true
    }

    func collections(in books: [Book]) -> [PersonalCollection] {
        let bookIDs = Set(books.map(\.id))
        return store.collections.filter { collection in
            memberships(forCollection: collection.id).contains { bookIDs.contains($0) }
        }.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    func isMember(_ collectionID: UUID, bookID: UUID) -> Bool {
        memberships(forCollection: collectionID).contains(bookID)
    }

    func toggleMembership(collectionID: UUID, bookID: UUID) {
        setMembership(!isMember(collectionID, bookID: bookID),
                      collectionID: collectionID,
                      bookID: bookID)
    }

    func setMembership(_ isMember: Bool, collectionID: UUID, bookID: UUID) {
        var ids = memberships(forCollection: collectionID)
        if isMember {
            if !ids.contains(bookID) { ids.append(bookID) }
        } else {
            ids.removeAll { $0 == bookID }
        }
        if ids.isEmpty {
            store.memberships.removeValue(forKey: collectionID)
        } else {
            store.memberships[collectionID] = ids
        }
        save()
    }

    func memberships(forCollection collectionID: UUID) -> [UUID] {
        store.memberships[collectionID] ?? []
    }

    func collectionNames(for bookID: UUID) -> [String] {
        store.collections.filter { isMember($0.id, bookID: bookID) }
            .map(\.name)
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private func save() {
        let snapshot = store
        lastSave = _Concurrency.Task {
            do {
                try await storage.saveCollections(snapshot)
            } catch {
                print("No se han guardado las colecciones: \(error)")
            }
        }
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        for collection in store.collections {
            setMembership(false, collectionID: collection.id, bookID: book.id)
        }
    }

    // MARK: - ViewPlugin

    func bookRowView(for book: Book) -> some View {
        OptionalCaption(text: collectionNames(for: book.id).joined(separator: ", "))
    }

    func bookDetailView(for book: Book) -> some View {
        CollectionSection(
            collections: store.collections,
            isMember: { [weak self] id in
                self?.isMember(id, bookID: book.id) ?? false
            },
            newName: Binding(
                get: { self.newCollectionName },
                set: { self.newCollectionName = $0 }
            ),
            createCollection: {
                if let collection = self.createCollection(self.newCollectionName) {
                    self.setMembership(true, collectionID: collection.id, bookID: book.id)
                }
            },
            setMembership: { id, isMember in
                self.setMembership(isMember, collectionID: id, bookID: book.id)
            },
            removeCollection: { id in
                self.removeCollection(id: id)
            }
        )
    }

    func settingsView() -> some View {
        Toggle("Mostrar colecciones", isOn: Binding(
            get: { self.config.showCollections },
            set: { self.config.showCollections = $0 }
        ))
    }

    // MARK: - LibraryFilterPlugin

    func libraryFilterView(for books: [Book]) -> some View {
        CollectionFilterSection(
            collections: store.collections,
            selection: Binding(
                get: { self.selectedFilter },
                set: { self.selectedFilter = $0 }
            )
        )
    }

    func filter(_ books: [Book]) -> [Book] {
        switch selectedFilter {
        case .all:
            return books
        case .collection(let id):
            guard store.collections.contains(where: { $0.id == id }) else {
                selectedFilter = .all
                return books
            }
            return books.filter { isMember(id, bookID: $0.id) }
        }
    }
}
#endif
