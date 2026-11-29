/// Lo que tiene todo plugin: una característica que se añade a la app sin que el
/// núcleo (modelo, ViewModel y vistas de la biblioteca) sepa cuál es.
protocol FeaturePlugin: AnyObject {
    /// Nombre del plugin: identifica sus vistas, así que no se repite.
    var name: String { get }
}
