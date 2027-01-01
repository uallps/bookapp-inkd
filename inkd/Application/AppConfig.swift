import Foundation
import Observation

/// Feature flags en ejecución: qué características muestra la app.
/// Es configuración de la aplicación, no datos de los libros. Cada flag se guarda en
/// UserDefaults al cambiar, así que se conserva al cerrar y volver a abrir la app.
///
/// Como en la plantilla, los flags existen en todos los productos; solo los usa el
/// plugin de cada característica, que además aporta su interruptor a Ajustes.
@Observable
final class AppConfig {
    /// F1: mostrar el progreso de lectura en la lista y la sección «Progreso» en el detalle.
    var showProgress: Bool {
        didSet { store(showProgress, forKey: "showProgress") }
    }
    /// F2: mostrar el resumen de notas y citas en la lista.
    var showNotes: Bool {
        didSet { store(showNotes, forKey: "showNotes") }
    }
    /// F4: mostrar la puntuación y reseña personal en la lista y el detalle.
    var showReviews: Bool {
        didSet { store(showReviews, forKey: "showReviews") }
    }
    /// F3: mostrar la categoría en la lista.
    var showCategories: Bool {
        didSet { store(showCategories, forKey: "showCategories") }
    }
    /// F5: mostrar el total de libros y su recuento por estado.
    var showStatistics: Bool {
        didSet { store(showStatistics, forKey: "showStatistics") }
    }
    /// O1: mostrar «Prestado a…» en la lista.
    var showLoans: Bool {
        didSet { store(showLoans, forKey: "showLoans") }
    }
    /// O2: mostrar las fechas de lectura en la lista.
    var showReadingDates: Bool {
        didSet { store(showReadingDates, forKey: "showReadingDates") }
    }

    /// O3: mostrar «Abandonado» en la lista y en el detalle.
    var showAbandoned: Bool {
        didSet { store(showAbandoned, forKey: "showAbandoned") }
    }
    /// O4: mostrar la exportación debajo de la lista.
    var showExport: Bool {
        didSet { store(showExport, forKey: "showExport") }
    }
    /// Opcional: mostrar el marcado y el filtro de favoritos.
    var showFavorites: Bool {
        didSet { store(showFavorites, forKey: "showFavorites") }
    }
    /// Opcional: ocultar los libros archivados y mostrar el acceso a la pantalla Archivados.
    var showArchive: Bool {
        didSet { store(showArchive, forKey: "showArchive") }
    }
    /// Opcional: mostrar colecciones personalizadas y su filtro.
    var showCollections: Bool {
        didSet { store(showCollections, forKey: "showCollections") }
    }
    /// Original: mostrar el objetivo anual debajo de la lista.
    var showReadingGoal: Bool {
        didSet { store(showReadingGoal, forKey: "showReadingGoal") }
    }
    /// Original: cuántos libros se quieren leer este año (la meta del objetivo anual).
    var readingGoal: Int {
        didSet { store(readingGoal, forKey: "readingGoal") }
    }

    /// Dónde se guardan los libros. En UserDefaults se guarda su nombre ("JSON", "SwiftData").
    var storageType: StorageType {
        didSet { store(storageType.rawValue, forKey: "storageType") }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // F1 empieza desactivada: la sesión 4 pide declarar los flags comunes apagados.
        // Se enciende en Ajustes y la elección se conserva en UserDefaults.
        showProgress = defaults.object(forKey: "showProgress") as? Bool ?? false
        showNotes = defaults.object(forKey: "showNotes") as? Bool ?? true
        showReviews = defaults.object(forKey: "showReviews") as? Bool ?? true
        showCategories = defaults.object(forKey: "showCategories") as? Bool ?? true
        showStatistics = defaults.object(forKey: "showStatistics") as? Bool ?? true
        showLoans = defaults.object(forKey: "showLoans") as? Bool ?? true
        showReadingDates = defaults.object(forKey: "showReadingDates") as? Bool ?? true
        showAbandoned = defaults.object(forKey: "showAbandoned") as? Bool ?? true
        showExport = defaults.object(forKey: "showExport") as? Bool ?? true
        showFavorites = defaults.object(forKey: "showFavorites") as? Bool ?? true
        showArchive = defaults.object(forKey: "showArchive") as? Bool ?? true
        showCollections = defaults.object(forKey: "showCollections") as? Bool ?? true
        showReadingGoal = defaults.object(forKey: "showReadingGoal") as? Bool ?? true
        readingGoal = defaults.object(forKey: "readingGoal") as? Int ?? 12
        storageType = StorageType(rawValue: defaults.string(forKey: "storageType") ?? "") ?? .json
    }

    /// Una configuración para las vistas previas, con unos ajustes propios: cambiar un
    /// interruptor en el lienzo no toca los ajustes de la app de verdad.
    static var preview: AppConfig {
        AppConfig(defaults: UserDefaults(suiteName: "inkd.previews")!)
    }

    private func store(_ value: Any, forKey key: String) {
        defaults.set(value, forKey: key)
        // En Linux y Windows, UserDefaults escribe en disco más tarde: lo forzamos ya.
        defaults.synchronize()
    }
}
