#if Colecciones
import Foundation

struct PersonalCollection: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

enum CollectionName {
    static func clean(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func unique(_ names: [String]) -> [PersonalCollection] {
        var seen = Set<String>()
        var result: [PersonalCollection] = []
        for name in names {
            guard let cleaned = clean(name),
                  seen.insert(cleaned.lowercased()).inserted else { continue }
            result.append(PersonalCollection(name: cleaned))
        }
        return result.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }
}

struct CollectionStore: Codable, Equatable {
    var collections: [PersonalCollection]
    var memberships: [UUID: [UUID]]

    init(collections: [PersonalCollection] = [], memberships: [UUID: [UUID]] = [:]) {
        self.collections = collections
        self.memberships = memberships
    }
}

enum CollectionFilter: Hashable {
    case all
    case collection(UUID)

    var title: String {
        switch self {
        case .all: return "Todas las colecciones"
        case .collection(let id): return id.uuidString
        }
    }
}
#endif
