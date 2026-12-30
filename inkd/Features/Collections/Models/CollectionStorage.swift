#if Colecciones
import Foundation

protocol CollectionStorageProvider {
    func loadCollections() async throws -> CollectionStore
    func saveCollections(_ store: CollectionStore) async throws
}

final class JSONCollectionStorage: CollectionStorageProvider {
    private let fileURL: URL

    init(filename: String = "collections.json", directory: URL? = nil) {
        let folder = directory
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = folder.appendingPathComponent(filename)
    }

    nonisolated deinit {}

    func loadCollections() async throws -> CollectionStore {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(CollectionStore.self, from: data)
    }

    func saveCollections(_ store: CollectionStore) async throws {
        let data = try JSONEncoder().encode(store)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try data.write(to: fileURL)
    }
}

final class MockCollectionStorage: CollectionStorageProvider {
    private var store: CollectionStore

    init(_ store: CollectionStore = CollectionStore()) {
        self.store = store
    }

    nonisolated deinit {}

    func loadCollections() async throws -> CollectionStore { store }
    func saveCollections(_ store: CollectionStore) async throws { self.store = store }
}
#endif
