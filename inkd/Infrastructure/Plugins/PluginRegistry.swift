import SwiftUI

/// Registro de plugins. El núcleo habla con el registro, nunca con un plugin concreto.
final class PluginRegistry {
    /// El registro de la app (patrón Singleton).
    static let shared = PluginRegistry()

    /// Los plugins registrados, en el orden en que se registraron.
    private(set) var plugins: [FeaturePlugin] = []

    /// La app usa siempre `shared`; las pruebas crean el suyo para no mezclarse.
    init() {}

    /// Añade un plugin. Registrar dos veces el mismo no hace nada.
    func register(_ plugin: FeaturePlugin) {
        guard !plugins.contains(where: { $0 === plugin }) else { return }
        plugins.append(plugin)
    }

    // MARK: - Avisos a los plugins de datos

    private var dataPlugins: [DataPlugin] {
        plugins.compactMap { $0 as? DataPlugin }
    }

    /// Avisa de que un libro se va a borrar.
    func notifyBookWillBeDeleted(_ book: Book) {
        for plugin in dataPlugins {
            plugin.willDeleteBook(book)
        }
    }

    /// Avisa de que un libro se ha borrado.
    func notifyBookDidDelete(id: UUID) {
        for plugin in dataPlugins {
            plugin.didDeleteBook(id: id)
        }
    }

    /// Avisa de que un libro ha cambiado de estado de lectura.
    func notifyBookDidChangeStatus(_ book: Book, from oldStatus: ReadingStatus) {
        for plugin in dataPlugins {
            plugin.bookDidChangeStatus(book, from: oldStatus)
        }
    }

    // MARK: - Vistas de los plugins

    private var viewPlugins: [any ViewPlugin] {
        plugins.compactMap { $0 as? any ViewPlugin }
    }

    /// Lo que añaden a la fila de un libro los plugins activos, en orden de registro.
    func bookRowViews(for book: Book) -> [PluginView] {
        viewPlugins.filter(\.isEnabled).map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.bookRowView(for: book)))
        }
    }

    /// Lo que añaden al detalle de un libro los plugins activos.
    func bookDetailViews(for book: Book) -> [PluginView] {
        viewPlugins.filter(\.isEnabled).map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.bookDetailView(for: book)))
        }
    }

    /// Los ajustes de todos los plugins, también de los apagados: así se pueden volver a encender.
    func settingsViews() -> [PluginView] {
        viewPlugins.map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.settingsView()))
        } + actionPlugins.map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.actionSettingsView()))
        }
    }

    // MARK: - Acciones sobre la biblioteca

    private var actionPlugins: [any LibraryActionPlugin] {
        plugins.compactMap { $0 as? any LibraryActionPlugin }
    }

    /// Los controles de las acciones activas.
    func libraryActionViews(for books: [Book]) -> [PluginView] {
        actionPlugins.filter(\.isEnabled).map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.libraryActionView(for: books)))
        }
    }

    // MARK: - Filtros de la biblioteca

    private var activeFilters: [any LibraryFilterPlugin] {
        plugins.compactMap { $0 as? any LibraryFilterPlugin }.filter(\.isEnabled)
    }

    /// Los controles de los filtros activos.
    func libraryFilterViews(for books: [Book]) -> [PluginView] {
        activeFilters.map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.libraryFilterView(for: books)))
        }
    }

    /// Los libros que pasan todos los filtros activos.
    func visibleBooks(_ books: [Book]) -> [Book] {
        activeFilters.reduce(books) { result, plugin in plugin.filter(result) }
    }
}

/// Una vista aportada por un plugin, lista para un `ForEach`.
struct PluginView: Identifiable {
    /// El nombre del plugin: no hay dos iguales.
    let id: String
    /// Vistas de tipos distintos guardadas con un tipo común (borrado de tipo).
    let view: AnyView
}
