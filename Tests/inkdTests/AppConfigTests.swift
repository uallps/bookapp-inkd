import Foundation
import Testing
@testable import inkd

/// Pruebas de los ajustes. Usan su propio UserDefaults («inkdTests.AppConfig»), no el de la
/// app: no cambian los ajustes de verdad. Es una clase para poder limpiar al terminar: Swift
/// Testing crea una instancia nueva para cada prueba, así que `init` prepara y `deinit` limpia.
/// `.serialized`: todas comparten esos ajustes, así que se ejecutan de una en una.
@Suite("Ajustes: AppConfig", .serialized)
final class AppConfigTests {
    static let suiteName = "inkdTests.AppConfig"
    let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: Self.suiteName)!
        // Empezamos siempre con los ajustes vacíos, como la primera vez que se abre la app.
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    deinit {
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    @Test("La primera vez se muestra todo y se guarda en JSON")
    func defaultValues() {
        let config = AppConfig(defaults: defaults)

        #expect(config.showNotes)
        #expect(config.showReviews)
        #expect(config.showCategories)
        #expect(config.showLoans)
        #expect(config.showReadingDates)
        #expect(config.showAbandoned)
        #expect(config.showExport)
        #expect(config.showFavorites)
        #expect(config.showArchive)
        #expect(config.showReadingGoal)
        #expect(config.readingGoal == 12)
        #expect(config.storageType == .json)
    }

    @Test("Los cambios se conservan al volver a abrir la app")
    func changesArePersisted() {
        let config = AppConfig(defaults: defaults)
        config.showNotes = false
        config.showReviews = false
        config.showAbandoned = false
        config.showFavorites = false
        config.showArchive = false
        config.showReadingGoal = false
        config.readingGoal = 30

        // Una configuración nueva sobre los mismos ajustes: como al reiniciar.
        let reopened = AppConfig(defaults: defaults)

        #expect(reopened.showNotes == false)
        #expect(reopened.showReviews == false)
        #expect(reopened.showAbandoned == false)
        #expect(reopened.showFavorites == false)
        #expect(reopened.showArchive == false)
        #expect(reopened.showReadingGoal == false)
        #expect(reopened.readingGoal == 30)
        #expect(reopened.showLoans)
    }

    @Test("Un almacenamiento desconocido vuelve a JSON")
    func unknownStorageFallsBackToJSON() {
        defaults.set("Papel", forKey: "storageType")
        let config = AppConfig(defaults: defaults)
        #expect(config.storageType == .json)
    }

    @Test("La configuración de las vistas previas no es la de la app")
    func previewConfigUsesItsOwnDefaults() {
        let before = UserDefaults.standard.object(forKey: "showExport")
        let preview = AppConfig.preview
        defer { UserDefaults(suiteName: "inkd.previews")!.removePersistentDomain(forName: "inkd.previews") }

        preview.showExport = !preview.showExport

        #expect(UserDefaults.standard.object(forKey: "showExport") as? Bool == before as? Bool)
    }
}
