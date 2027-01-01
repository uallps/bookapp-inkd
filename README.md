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
| Valoraciones | Valoraciones y reseñas (F4) | scheme `inkd Valoraciones` | `swift run --traits Valoraciones inkd` |
| Estadisticas | Estadísticas: total y recuento por estado (F5) | scheme `inkd Estadisticas` | `swift run --traits Estadisticas inkd` |
| Prestamos | Préstamos | scheme `inkd Prestamos` | `swift run --traits Prestamos inkd` |
| FechasLectura | Fechas de lectura | scheme `inkd FechasLectura` | `swift run --traits FechasLectura inkd` |
| Abandonados | Libros abandonados, con página y motivo | scheme `inkd Abandonados` | `swift run --traits Abandonados inkd` |
| Exportar | Exportar la biblioteca a CSV o Markdown | scheme `inkd Exportar` | `swift run --traits Exportar inkd` |
| Favoritos | Marcar libros como favoritos y filtrarlos (**opcional, no CORE**) | scheme `inkd Favoritos` | `swift run --traits Favoritos inkd` |
| Archivados | Archivar libros para ocultarlos de la biblioteca (**opcional**) | scheme `inkd Archivados` | `swift run --traits Archivados inkd` |
| Colecciones | Crear colecciones personalizadas y filtrar por colección (**opcional**) | Incluida en `inkd Completo` | `swift run --traits Colecciones inkd` |
| Edicion | Formato y edición: formato del ejemplar, editorial e idioma, con filtro por formato | scheme `inkd Edicion` | `swift run --traits Edicion inkd` |
| Completo | Todas las anteriores (el «Premium») | scheme `inkd Completo` | `swift run --traits Completo inkd` |

Funcionalidades basicas completadas y faltan por terminar algunas caracteristicas adicionales 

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

**Favoritos** es una característica opcional, no CORE: no cambia `Book`. Su plugin guarda
en `favorites.json` solo los ids marcados, muestra una estrella en la fila y un interruptor
en el detalle, y aporta el filtro «Solo favoritos» a la biblioteca. Al desactivarlo en
Ajustes se ocultan sus controles y deja de filtrar, pero las marcas se conservan.

**Archivados** también es opcional e independiente: guarda en `archive.json` solo los ids
archivados. El detalle permite archivar y desarchivar; la biblioteca oculta los archivados
y muestra un botón «Archivados» que abre una pantalla propia para consultarlos y
devolverlos a la lista principal. No se modifica `Book`, no se pierde información y el
estado de lectura o el abandono no cambian. Sin el trait
`Archivados`, todos los libros se ven y `archive.json` no se toca. Al desactivarlo en Ajustes
se muestran todos los libros, pero las marcas se conservan para cuando se reactive.
Estadísticas y Exportar siguen trabajando con la biblioteca completa: archivar solo cambia
lo que aparece en la lista principal.

**Formato y edición** es una original, independiente de las demás: guarda en `editions.json`
el formato del ejemplar (papel, ebook o audiolibro), la editorial y el idioma de cada libro.
La fila los resume («Audiolibro · Minotauro · Español»), el detalle los edita y la
biblioteca se puede filtrar por formato. Todos los datos son opcionales: si se vacían, el
libro deja de tener entrada. Al desactivarlo en Ajustes se ocultan sus controles y deja de
filtrar, pero los datos se conservan.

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

Cada plugin guarda sus datos aparte, siempre en JSON en Documentos: `progress.json`,
`categories.json`,
`notes.json`, `reviews.json`, `loans.json`, `reading-dates.json`, `abandoned.json`, `favorites.json`,
`archive.json` y `editions.json`. Los datos de características que hubiera dentro de un `books.json` anterior
a los plugins ya no se leen.

SwiftData solo existe en los sistemas de Apple: su código está dentro de `#if canImport(SwiftData)`,
así que en Linux y Windows no se compila y la app guarda siempre en JSON.

## Pruebas y vistas previas (sesión 10)

Las pruebas están en `Tests/inkdTests/`, con Swift Testing, y se ejecutan **una vez por producto**:
las de cada característica están dentro de su `#if` y solo existen en los productos que la llevan.

| Dónde | Cómo |
|---|---|
| Xcode | `Cmd+U` con el scheme `inkd` (producto base, target `inkdTests`) |
| Mac, otro producto | `xcodebuild test -project inkd.xcodeproj -scheme inkd -destination 'platform=macOS' SWIFT_ACTIVE_COMPILATION_CONDITIONS="DEBUG Progreso Notas Valoraciones Categorias Prestamos FechasLectura Abandonados Exportar Favoritos Archivados Edicion"` |
| Linux y Windows | `swift test` (base) o `swift test --traits Completo` |

Qué se prueba, sin disco ni interfaz (los dobles están en `TestDoubles.swift`):

| Tipo | Ejemplos |
|---|---|
| Unitarias | `Book` y su JSON, `LibraryViewModel` con un espía de almacenamiento, `AppConfig`, cada característica |
| Integración | Borrar un libro en el ViewModel y comprobar que **cada plugin de datos** borra el suyo |
| Almacenamiento | `JSONStorageProvider` y `JSONPluginStorage` escriben en una carpeta temporal, nunca en Documentos |

Para que el código se deje probar, el ViewModel recibe el almacenamiento y el registro de plugins,
y guarda `lastSave` (las pruebas esperan con `await viewModel.lastSave?.value`, sin `sleep`).

**Vistas previas.** Cada vista tiene `#Preview` con libros de ejemplo
(`MockStorageProvider.exampleBooks`) y una configuración propia (`AppConfig.preview`): no tocan
`books.json` ni los ajustes de la app. En Linux y Windows solo se comprueba que compilan.
Los plugins los registra la app al arrancar y en una vista previa no arranca, así que la fila
no enseña lo que ellos añaden; sus secciones tienen vistas previas propias.

**Pipeline.** `productos.yml` ejecuta las pruebas de cada producto antes de compilarlo, en los
tres sistemas, y en cada pull request comenta los enlaces de descarga de los paquetes.
`main` está protegido: solo se entra por pull request, con las comprobaciones en verde y una
aprobación (Settings → Rules → Rulesets).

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
