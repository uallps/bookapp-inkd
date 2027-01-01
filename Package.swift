// swift-tools-version: 6.2
// Paquete para Linux y Windows. Compila la MISMA carpeta inkd/ que usa Xcode
// (en Mac se abre inkd.xcodeproj y se usa el SwiftUI de Apple).
import PackageDescription

#if os(Linux)
let backend: Target.Dependency = .product(name: "BackendGTK4", package: "SwiftOpenUI")
#elseif os(Windows)
let backend: Target.Dependency = .product(name: "BackendWin32", package: "SwiftOpenUI")
#else
let backend: Target.Dependency? = nil
#endif

// Mismos ajustes de Swift para la app y para los tests (la app es MainActor por defecto).
let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v5),
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "inkd",
    // Productos de la línea: cada trait activo es una variable de compilación (#if Notas).
    // En Xcode, el mismo papel lo cumple un target por producto («inkd Notas»…).
    // El producto completo: swift run --traits Completo inkd
    traits: [
        .trait(name: "Progreso", description: "F1: total de páginas, página actual y porcentaje leído"),
        .trait(name: "Notas", description: "F2: notas y citas personales de cada libro"),
        .trait(name: "Valoraciones", description: "F4: puntuación y reseña personal de cada libro"),
        .trait(name: "Categorias", description: "F3: categoría de cada libro y filtro de la biblioteca"),
        .trait(name: "Estadisticas", description: "F5: total de libros y recuento por estado de lectura"),
        .trait(name: "Prestamos", description: "Original: a quién se ha prestado un libro y desde cuándo"),
        .trait(name: "FechasLectura", description: "Original: fechas de inicio y fin de lectura, automáticas"),
        .trait(name: "Abandonados", description: "Original: libros dejados a medias, con página y motivo"),
        .trait(name: "Exportar", description: "Original: exportar la biblioteca a CSV o Markdown"),
        .trait(name: "Favoritos", description: "Opcional: marcar libros como favoritos y filtrarlos"),
        .trait(name: "Archivados", description: "Opcional: archivar libros para ocultarlos de la biblioteca principal"),
        .trait(name: "Colecciones", description: "Opcional: crear colecciones personalizadas y filtrar libros"),
        .trait(name: "Edicion", description: "Original: formato, editorial e idioma de cada libro, con filtro por formato"),
        // Un producto es una selección de características.
        .trait(name: "Completo", description: "Producto completo (Premium): todas las características",
               enabledTraits: ["Progreso", "Notas", "Valoraciones", "Categorias", "Estadisticas", "Prestamos", "FechasLectura", "Abandonados", "Exportar", "Favoritos", "Archivados", "Colecciones", "Edicion"]),
    ],
    dependencies: [
        .package(url: "https://github.com/uallps/SwiftOpenUI.git", branch: "uallps"),
    ],
    targets: [
        // Sustituye al SwiftUI de Apple: `import SwiftUI` trae SwiftOpenUI y su backend.
        .target(
            name: "SwiftUI",
            dependencies: [.product(name: "SwiftOpenUI", package: "SwiftOpenUI")] + [backend].compactMap { $0 },
            path: "Compat/SwiftUI"
        ),
        // Mismos ajustes de Swift que el proyecto de Xcode.
        .executableTarget(
            name: "inkd",
            dependencies: ["SwiftUI"],
            path: "inkd",
            exclude: ["Assets.xcassets"],
            swiftSettings: swiftSettings
        ),
        // Pruebas unitarias (Swift Testing). Las de cada característica van dentro de su `#if`:
        //   swift test                                  → núcleo
        //   swift test --traits Notas,Categorias        → núcleo + esas características
        .testTarget(
            name: "inkdTests",
            dependencies: ["inkd"],
            path: "Tests/inkdTests",
            swiftSettings: swiftSettings
        ),
    ]
)
