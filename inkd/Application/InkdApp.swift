import SwiftUI

@main
struct InkdApp: App {
    /// Una sola configuración para toda la app: la comparten Biblioteca y Ajustes.
    @State private var config: AppConfig
    @State private var selection: String? = "biblioteca"

    /// Los plugins se crean y se registran una sola vez, al arrancar la app. Es el único
    /// sitio fuera de `Features/` que los nombra. Cada producto registra los de sus
    /// características (el base, ninguno); el orden es el de sus vistas en pantalla.
    init() {
        let config = AppConfig()
#if Progreso
        PluginRegistry.shared.register(ProgressPlugin(config: config))
#endif
#if Categorias
        PluginRegistry.shared.register(CategoriesPlugin(config: config))
#endif
#if Estadisticas
        PluginRegistry.shared.register(StatisticsPlugin(config: config))
#endif
#if FechasLectura
        PluginRegistry.shared.register(ReadingDatesPlugin(config: config))
#endif
#if Prestamos
        PluginRegistry.shared.register(LoansPlugin(config: config))
#endif
#if Notas
        PluginRegistry.shared.register(NotesPlugin(config: config))
#endif
#if Valoraciones
        PluginRegistry.shared.register(ReviewsPlugin(config: config))
#endif
#if Abandonados
        PluginRegistry.shared.register(AbandonedPlugin(config: config))
#endif
#if Exportar
        PluginRegistry.shared.register(ExportPlugin(config: config))
#endif
#if Favoritos
        PluginRegistry.shared.register(FavoritesPlugin(config: config))
#endif
#if Archivados
        PluginRegistry.shared.register(ArchivePlugin(config: config))
#endif
#if Colecciones
        PluginRegistry.shared.register(CollectionsPlugin(config: config))
#endif
#if ObjetivoAnual
        PluginRegistry.shared.register(ReadingGoalPlugin(config: config))
#endif
        _config = State(wrappedValue: config)
    }

    var body: some Scene {
        WindowGroup {
#if os(iOS)
            TabView {
                LibraryView(storageProvider: config.storageType.makeProvider())
                    // Las pestañas conservan su estado: al cambiar de almacenamiento se rehace la lista.
                    .id(config.storageType)
                    .tabItem { Label("Biblioteca", systemImage: "books.vertical") }
                SettingsView()
                    .tabItem { Label("Ajustes", systemImage: "gearshape") }
            }
            .environment(config)
#else
            NavigationSplitView {
                List(selection: $selection) {
                    NavigationLink(value: "biblioteca") {
                        Label("Biblioteca", systemImage: "books.vertical")
                    }
                    NavigationLink(value: "ajustes") {
                        Label("Ajustes", systemImage: "gearshape")
                    }
                }
            } detail: {
                switch selection {
                case "biblioteca":
                    // La biblioteca se crea al elegirla, con el almacenamiento elegido en Ajustes.
                    LibraryView(storageProvider: config.storageType.makeProvider())
                case "ajustes":
                    SettingsView()
                default:
                    Text("Elige una opción")
                }
            }
            .environment(config)
#endif
        }
    }
}
