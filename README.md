# inkd

App de gestión de libros desarrollada como línea de productos software en la asignatura
Líneas de Productos Software (UAL), curso 2026-27. Parte de la plantilla TaskApp del profesor.

El mismo código de la carpeta `inkd/` funciona en los tres sistemas:

| Sistema | Cómo se ejecuta | Interfaz |
|---|---|---|
| macOS | Abrir `inkd.xcodeproj` en Xcode y pulsar ▶ | SwiftUI de Apple |
| Linux | `swift run inkd` (necesita `libgtk-4-dev` y `libfontconfig-dev`) | [SwiftOpenUI](https://github.com/uallps/SwiftOpenUI) con GTK 4 |
| Windows | `swift run inkd` | SwiftOpenUI con Win32 |

En Linux y Windows, `Package.swift` añade un módulo llamado `SwiftUI` (carpeta `Compat/`)
que reexporta SwiftOpenUI, así que `import SwiftUI` funciona sin cambiar el código.

## Productos

Un producto es una selección de características, y cada característica es un plugin:

| Producto | Características | Xcode (Mac) | Linux y Windows |
|---|---|---|---|
| Base | Solo el núcleo | scheme `inkd` | `swift run inkd` |
| Progreso | Progreso de lectura: páginas y porcentaje (F1) | scheme `inkd Progreso` | `swift run --traits Progreso inkd` |
| Notas | Notas y citas (F2) | scheme `inkd Notas` | `swift run --traits Notas inkd` |
| Categorias | Categorías (F3) | scheme `inkd Categorias` | `swift run --traits Categorias inkd` |
| Estadisticas | Estadísticas: total y recuento por estado (F5) | scheme `inkd Estadisticas` | `swift run --traits Estadisticas inkd` |
| Prestamos | Préstamos | scheme `inkd Prestamos` | `swift run --traits Prestamos inkd` |
| FechasLectura | Fechas de lectura | scheme `inkd FechasLectura` | `swift run --traits FechasLectura inkd` |
| Abandonados | Libros abandonados, con página y motivo | scheme `inkd Abandonados` | `swift run --traits Abandonados inkd` |
| Exportar | Exportar la biblioteca a CSV o Markdown | scheme `inkd Exportar` | `swift run --traits Exportar inkd` |
| Completo | Todas las anteriores (el «Premium») | scheme `inkd Completo` | `swift run --traits Completo inkd` |

Pendientes de implementar: F4 y el resto de características originales.

## Arquitectura: plugins (sesiones 7 y 8)

```
inkd/
├── Application/       punto de entrada (registra los plugins del producto), AppConfig, tema
├── Core/              Book, ViewModel y vistas básicas: no nombran ninguna característica
├── Features/<Nombre>/ un plugin por característica: sus datos, sus reglas y sus vistas
└── Infrastructure/
    ├── Persistence/   BookStorageProvider (JSON, SwiftData)
    └── Plugins/       protocolos, registro y almacenamiento de los plugins
```

| Protocolo | Para qué |
|---|---|
| `DataPlugin` | Datos propios; el registro avisa al borrar un libro o cambiar su estado |
| `ViewPlugin` | Vistas en la fila, el detalle y Ajustes |
| `LibraryFilterPlugin` | Controles encima de la lista y filtrado de la biblioteca |
| `LibraryActionPlugin` | Acciones o resúmenes sobre la biblioteca entera, debajo de la lista |

El diagrama de clases está en [docs/plugins.puml](docs/plugins.puml).

### Cómo añadir una característica

1. Crear `inkd/Features/<Nombre>/` con su plugin (usa `PluginData` para guardar sus datos),
   todo dentro de `#if <Nombre>`. `Book` no se toca.
2. Registrarlo en `InkdApp.init()`, dentro de `#if <Nombre>`.
3. Añadir el trait en `Package.swift` (y a `enabledTraits` de `Completo`).
4. Añadir el target en Xcode con el trait en *Active Compilation Conditions* (y la
   condición también en `inkd Completo`).
5. Añadir su flag en `AppConfig`, sus tests, y el producto en `productos.yml` y en esta tabla.

## Integración y entrega continuas (sesión 9)

- [ci.yml](.github/workflows/ci.yml): en cada push compila, pasa los tests y prueba la interfaz.
- [productos.yml](.github/workflows/productos.yml): en cada PR y push a `main` compila todos los
  productos en los tres sistemas y guarda paquetes y capturas. Al subir una etiqueta `v*` crea
  la release. Avisa en Discord si el repositorio tiene el secreto `DISCORD_WEBHOOK`.

## Almacenamiento (desde la sesión 7)

Los libros se guardan detrás del protocolo `BookStorageProvider`, con dos alternativas (solo una activa):

| Alternativa | Dónde | Cómo se elige |
|---|---|---|
| JSON | `books.json` en la carpeta Documentos | Por defecto, en los tres sistemas |
| SwiftData | `inkd.store` en Application Support | Ajustes → Almacenamiento (solo macOS e iOS) |

Cada plugin guarda sus datos aparte, siempre en JSON en Documentos: `categories.json`,
`notes.json`, `loans.json`, `reading-dates.json` y `abandoned.json`. Los datos de características que hubiera
dentro de un `books.json` anterior a los plugins ya no se leen.

SwiftData solo existe en los sistemas de Apple: su código está dentro de `#if canImport(SwiftData)`,
así que en Linux y Windows no se compila y la app guarda siempre en JSON.

El progreso de lectura (F1) no está dentro de `Book`: tiene su propio ViewModel y su propio
fichero, `progress.json`, también en Documentos. Cada entrada se une a su libro por el id y se
guarda siempre en JSON, elija lo que elija Ajustes para los libros.

## Pruebas

Pruebas unitarias con Swift Testing en `Tests/inkdTests/`. Las del núcleo siempre se
ejecutan; las de cada característica están dentro de su `#if` y solo con su trait:

```sh
swift test                                              # núcleo
swift test --traits Progreso                            # núcleo + F1
swift test --traits Notas,Categorias                    # núcleo + F2 + F3
swift test --traits Completo                            # todo
```

La CI las ejecuta en Linux y Windows en cada push. Las pruebas del almacenamiento usan
`MockStorageProvider` (o un fichero temporal con nombre único) y nunca tocan tu `books.json`.

## Flujo de trabajo con Git (Git Flow)

Seguimos el modelo de ramas de la asignatura:

- `main`: código estable.
- `develop`: rama de integración de las características.
- `feature/<característica>-<nombre>`: una rama por característica y por persona
  (por ejemplo `feature/f3-categorias-diogo`), creada a partir de `develop`.

```sh
git switch develop && git pull
git switch -c feature/f3-categorias-diogo      # trabajar y confirmar con mensajes descriptivos
git switch develop
git merge --no-ff feature/f3-categorias-diogo  # --no-ff deja visible la rama en el historial
git log --oneline --graph                      # ver el historial con las ramas
```

Convenciones:

1. Commits pequeños, con prefijo `feat:`, `fix:`, `test:` o `ci:`. El código y sus pruebas
   van en el mismo commit, así cada commit compila y pasa `swift test`.
2. Antes de integrar en `develop`, pasar `swift test` (ver Pruebas) y ponerse al día con
   `git pull` en `develop`.
3. Las integraciones se hacen con `--no-ff` (o con *Create a merge commit* si es por PR),
   no con *Squash*: así se conservan los commits de cada rama y se ve cuándo entró un fallo.
4. Un fallo se arregla con un commit `fix:` que añade primero el test que lo reproduce.
5. `project.pbxproj` y `Package.swift` los toca todo el equipo y es donde habrá conflictos:
   se resuelven conservando lo de las dos ramas. Un `.swift` nuevo dentro de `inkd/` no toca
   `project.pbxproj` (carpeta sincronizada), así que no da conflicto.
