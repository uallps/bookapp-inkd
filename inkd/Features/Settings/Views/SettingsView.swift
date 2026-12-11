import SwiftUI

/// Pantalla de Ajustes: activa o desactiva las características en ejecución.
/// Cada plugin aporta su interruptor: aquí no se nombra ninguno.
struct SettingsView: View {
    @Environment(AppConfig.self) private var config

    var body: some View {
        // El entorno solo se puede leer mientras se dibuja la vista: nos quedamos aquí con el
        // objeto para que los interruptores lo usen al pulsarlos (como `@Bindable var config`
        // en la plantilla; leer `self.config` dentro del clic cierra la app en Windows).
        let config = config
        let pluginSettings = PluginRegistry.shared.settingsViews()
        Form {
            Section(header: Text("Características")) {
                Text("Elige qué información se ve en la lista de libros.")
                    .inkdCaption()
                ForEach(pluginSettings) { pluginView in
                    pluginView.view
                }
                // El producto base no registra ningún plugin.
                if pluginSettings.isEmpty {
                    Text("Este producto no tiene características opcionales.")
                        .inkdCaption()
                }
            }
#if canImport(SwiftData)
            // Solo en Apple hay dónde elegir; en Linux y Windows los libros van siempre en JSON.
            Section(header: Text("Almacenamiento")) {
                Picker("Guardar los libros en", selection: Self.storage(config)) {
                    ForEach(StorageType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
            }
#endif
        }
        .navigationTitle("Ajustes")
    }

    /// Enlace al tipo de almacenamiento de AppConfig.
    private static func storage(_ config: AppConfig) -> Binding<StorageType> {
        Binding(
            get: { config.storageType },
            set: { config.storageType = $0 }
        )
    }
}

// SettingsView lee AppConfig del entorno: la app lo pone al arrancar; aquí, una
// configuración de vista previa. Sin plugins registrados se ve como el producto base.
#Preview {
    SettingsView()
        .environment(AppConfig.preview)
}
