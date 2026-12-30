#if Colecciones
import Foundation
import Testing
@testable import inkd

struct CollectionsTests {
    private let books = [
        Book(title: "A"),
        Book(title: "B"),
        Book(title: "C"),
    ]

    private func makePlugin(
        storage: (any CollectionStorageProvider)? = nil
    ) async -> CollectionsPlugin {
        let plugin = CollectionsPlugin(
            config: makeTestConfig(),
            storage: storage ?? MockCollectionStorage())
        await plugin.load()
        return plugin
    }

    @Test func collectionNamesAreTrimmedAndBlankNamesRejected() {
        #expect(CollectionName.clean("  Viaje  ") == "Viaje")
        #expect(CollectionName.clean("") == nil)
        #expect(CollectionName.clean("   ") == nil)
    }

    @Test func createsCollectionAndRejectsCaseInsensitiveDuplicate() async {
        let plugin = await makePlugin()

        let collection = plugin.createCollection("  Viaje  ")

        #expect(collection?.name == "Viaje")
        #expect(plugin.createCollection("viaje") == nil)
        #expect(plugin.store.collections.count == 1)
        await plugin.lastSave?.value
    }

    @Test func membershipCanBeAddedRemovedAndShownOnBook() async {
        let plugin = await makePlugin()
        let collection = plugin.createCollection("Favoritos")!
        await plugin.lastSave?.value

        plugin.setMembership(true, collectionID: collection.id, bookID: books[0].id)
        #expect(plugin.isMember(collection.id, bookID: books[0].id))
        #expect(plugin.collectionNames(for: books[0].id) == ["Favoritos"])
        await plugin.lastSave?.value

        plugin.toggleMembership(collectionID: collection.id, bookID: books[0].id)
        #expect(!plugin.isMember(collection.id, bookID: books[0].id))
        #expect(plugin.collectionNames(for: books[0].id).isEmpty)
        await plugin.lastSave?.value
    }

    @Test func filterReturnsOnlyBooksInSelectedCollection() async {
        let plugin = await makePlugin()
        let travel = plugin.createCollection("Viaje")!
        let classics = plugin.createCollection("Clásicos")!
        await plugin.lastSave?.value
        plugin.setMembership(true, collectionID: travel.id, bookID: books[0].id)
        await plugin.lastSave?.value
        plugin.setMembership(true, collectionID: classics.id, bookID: books[1].id)
        await plugin.lastSave?.value

        plugin.selectedFilter = .collection(travel.id)
        #expect(plugin.filter(books).map(\.title) == ["A"])

        plugin.selectedFilter = .all
        #expect(plugin.filter(books).map(\.title) == ["A", "B", "C"])
    }

    @Test func removingCollectionClearsItsMembershipAndSelectedFilter() async {
        let plugin = await makePlugin()
        let collection = plugin.createCollection("Pendientes")!
        await plugin.lastSave?.value
        plugin.setMembership(true, collectionID: collection.id, bookID: books[0].id)
        await plugin.lastSave?.value
        plugin.selectedFilter = .collection(collection.id)

        plugin.removeCollection(id: collection.id)

        #expect(plugin.store.collections.isEmpty)
        #expect(plugin.memberships(forCollection: collection.id).isEmpty)
        #expect(plugin.selectedFilter == .all)
        #expect(plugin.filter(books).map(\.title) == ["A", "B", "C"])
        await plugin.lastSave?.value
    }

    @Test func deletingBookRemovesItsMembershipThroughRegistry() async {
        let book = Book(title: "Coleccionable")
        let plugin = await makePlugin()
        let collection = plugin.createCollection("Clásicos")!
        await plugin.lastSave?.value
        plugin.setMembership(true, collectionID: collection.id, bookID: book.id)
        await plugin.lastSave?.value
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(
            storage: SpyBookStorageProvider(booksToLoad: [book]),
            registry: registry)

        viewModel.removeBook(id: book.id)

        #expect(!plugin.isMember(collection.id, bookID: book.id))
        await plugin.lastSave?.value
    }

    @Test func collectionsPersistAndReloadFromJSON() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storage = JSONCollectionStorage(directory: directory)
        let plugin = await makePlugin(storage: storage)
        let collection = plugin.createCollection("Taller")!
        await plugin.lastSave?.value
        plugin.setMembership(true, collectionID: collection.id, bookID: books[0].id)
        await plugin.lastSave?.value

        let reloaded = await makePlugin(storage: storage)

        #expect(reloaded.store.collections == [collection])
        #expect(reloaded.isMember(collection.id, bookID: books[0].id))
    }
}
#endif
