import SwiftUI

/// Plugin que actúa sobre la biblioteca entera, no sobre un libro (por ejemplo,
/// exportarla o resumirla): aporta sus controles debajo de la lista y su ajuste.
protocol LibraryActionPlugin: FeaturePlugin {
    associatedtype ActionContent: View
    associatedtype ActionSettings: View

    /// Con el plugin apagado no se ven sus controles (su ajuste se muestra siempre).
    var isEnabled: Bool { get }

    /// Los controles de la acción, a partir de los libros de la biblioteca.
    @ViewBuilder func libraryActionView(for books: [Book]) -> ActionContent
    /// Sus ajustes, en la pantalla de Ajustes.
    @ViewBuilder func actionSettingsView() -> ActionSettings
}
