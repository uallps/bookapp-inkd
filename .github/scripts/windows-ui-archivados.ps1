# Prueba de interfaz en Windows de Archivados (trait Archivados): el botón abre una
# pantalla propia, archivar oculta el libro de Mis libros, desarchivar actualiza la lista
# al momento y la marca se conserva al reiniciar y al ocultar la característica.
. "$PSScriptRoot/ui.ps1"
swift build --product inkd --traits Archivados | Out-Null
$bin = swift build --product inkd --traits Archivados --show-bin-path

# Empezar sin datos ni ajustes guardados (¡en local borra tu biblioteca de Documentos!).
foreach ($f in "books", "notes", "categories", "loans", "reading-dates", "abandoned", "favorites", "archive") {
    Remove-Item (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "$f.json") -ErrorAction SilentlyContinue
}
Remove-Item (Join-Path $env:LOCALAPPDATA "inkd.exe.plist") -ErrorAction SilentlyContinue

function Count-Text([string]$text) { @(Get-Controls $w | Where-Object { $_.Text -eq $text }).Count }

function Click-Sidebar([string]$text) {
    $c = Get-Controls $w | Where-Object { $_.Text -eq $text -or $_.Text -like "* $text" } |
        Sort-Object X | Select-Object -First 1
    if (-not $c) { return $false }
    Click-At ($c.X + [int]($c.W / 2)) ($c.Y + [int]($c.H / 2))
    return $true
}

function Back-To-List {
    if (-not (Click-Text $w "← Back")) {
        if (-not (Click-Text $w "Back")) { throw "No hay botón para volver" }
    }
}

function Click-ButtonBelow($c) {
    $b = Get-Controls $w | Where-Object { $_.Class -like "SwiftUI*" -and $_.Y -ge ($c.Y + $c.H) } |
        Sort-Object Y | Select-Object -First 1
    if (-not $b) { throw "No hay botón debajo de '$($c.Text)'" }
    Click-At ($b.X + [int]($b.W / 2)) ($b.Y + [int]($b.H / 2))
}

# El NavigationLink «Archivados» se dibuja como SwiftUID2DSurface, sin texto de
# ventana. En la biblioteca es la única superficie ancha: «Añadir libro» es estrecha.
function Get-ArchivadosButton {
    Get-Controls $w | Where-Object {
        $_.Class -eq "SwiftUID2DSurface" -and $_.W -gt 300 -and $_.H -lt 120
    } | Sort-Object Y | Select-Object -First 1
}

function Click-ArchivadosButton {
    $b = Get-ArchivadosButton
    if (-not $b) { return $false }
    Click-At ($b.X + [int]($b.W / 2)) ($b.Y + [int]($b.H / 2))
    return $true
}

# Botón de acción a la derecha de un título (Desarchivar).
function Click-RightAction([string]$title) {
    $c = Get-Controls $w | Where-Object { $_.Text -eq $title } | Sort-Object Y | Select-Object -First 1
    if (-not $c) { throw "No hay una fila '$title'" }
    $b = Get-Controls $w | Where-Object {
        $_.Class -like "SwiftUI*" -and $_.X -gt $c.X -and $_.W -le 200 -and
        [math]::Abs(($_.Y + $_.H / 2) - ($c.Y + $c.H / 2)) -lt 30
    } | Sort-Object X -Descending | Select-Object -First 1
    if (-not $b) { throw "No hay acción a la derecha de '$title'" }
    Click-At ($b.X + [int]($b.W / 2)) ($b.Y + [int]($b.H / 2))
}

$app = Start-App "$bin\inkd.exe" "archivados"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "archivados-1-inicio"
if (-not (Get-ArchivadosButton)) { throw "No se ve el botón Archivados" }
if ((Count-Text "No hay libros archivados.") -ne 0) { throw "La lista archivada no debe estar incrustada en Mis libros" }
if ((Count-Text "El principito") -ne 1) { throw "El principito debería estar en Mis libros" }

# El botón abre una pantalla independiente; vacía al principio.
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir la pantalla Archivados" }
Snap $w "archivados-2-pantalla-vacia"
if ((Count-Text "No hay libros archivados.") -ne 1) { throw "La pantalla Archivados debería estar vacía" }
if ((Count-Text "El principito") -ne 0) { throw "La pantalla vacía no debe mostrar libros" }
Back-To-List
Snap $w "archivados-3-vuelta-a-mis-libros"
if ((Count-Text "El principito") -ne 1) { throw "Volver no debe alterar Mis libros" }

# Archivar desde el detalle.
if (-not (Click-Text $w "El principito")) { throw "No está la fila El principito" }
Snap $w "archivados-4-detalle"
$caption = Get-Controls $w | Where-Object { $_.Text -like "Archivarlo lo oculta*" } | Select-Object -First 1
if (-not $caption) { throw "El detalle no explica qué hace archivar" }
Click-ButtonBelow $caption
Snap $w "archivados-5-detalle-archivado"
if ((Count-Text "Este libro está archivado y no aparece en la biblioteca principal.") -ne 1) {
    throw "El detalle no muestra el libro como archivado"
}
Back-To-List
Snap $w "archivados-6-lista-sin-archivado"
if ((Count-Text "El principito") -ne 0) { throw "El libro archivado no debe seguir en Mis libros" }
if ((Count-Text "Cien años de soledad") -ne 1) { throw "Falta un libro no archivado" }
if ((Count-Text "El nombre del viento") -ne 1) { throw "Falta un libro no archivado" }

# La pantalla propia muestra el libro archivado.
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir la pantalla Archivados" }
Snap $w "archivados-7-pantalla-con-libro"
if ((Count-Text "El principito") -ne 1) { throw "El libro archivado no aparece en su pantalla" }
if ((Count-Text "Por leer") -ne 1) { throw "El libro archivado conserva su estado de lectura" }
Back-To-List

# La marca sobrevive al reinicio y no cambia el estado de lectura.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "archivados2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
Snap $w "archivados-8-tras-reiniciar"
if ((Count-Text "El principito") -ne 0) { throw "El archivado reaparece en Mis libros al reiniciar" }
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir Archivados tras reiniciar" }
Snap $w "archivados-9-archivado-tras-reiniciar"
if ((Count-Text "El principito") -ne 1) { throw "No se conserva el libro archivado" }
if ((Count-Text "Por leer") -ne 1) { throw "El archivado no conserva su estado de lectura" }
Back-To-List

# Ocultar Archivados muestra todos los libros sin borrar la marca.
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
Snap $w "archivados-10-ajustes"
if ((Count-Text "Mostrar archivados") -ne 1) { throw "No está el ajuste de Archivados" }
if (-not (Click-Text $w "Mostrar archivados")) { throw "No se puede desactivar Archivados" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
Snap $w "archivados-11-desactivado"
if (Get-ArchivadosButton) { throw "El botón sigue visible con Archivados apagado" }
if ((Count-Text "El principito") -ne 1) { throw "El libro archivado debería volver a Mis libros" }

# El ajuste se conserva y, al reactivarlo, la marca guardada vuelve a ocultarlo.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "archivados3"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
if (Get-ArchivadosButton) { throw "No se conserva el ajuste de Archivados" }
if ((Count-Text "El principito") -ne 1) { throw "El ajuste apagado debe mostrar todos los libros" }
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
if (-not (Click-Text $w "Mostrar archivados")) { throw "No se puede volver a activar Archivados" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
Snap $w "archivados-12-reactivado"
if (-not (Get-ArchivadosButton)) { throw "No vuelve el botón Archivados" }
if ((Count-Text "El principito") -ne 0) { throw "No se conserva la marca al reactivar" }

# Desarchivar actualiza la pantalla al momento y devuelve el libro a Mis libros.
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir Archivados" }
Snap $w "archivados-13-pantalla-antes-de-desarchivar"
Click-RightAction "El principito"
Snap $w "archivados-14-desarchivado-inmediato"
if ((Count-Text "No hay libros archivados.") -ne 1) { throw "La pantalla no se actualiza al desarchivar" }
if ((Count-Text "El principito") -ne 0) { throw "La fila desarchivada sigue en la pantalla" }
Back-To-List
Snap $w "archivados-15-de-vuelta-en-mis-libros"
if ((Count-Text "El principito") -ne 1) { throw "El principito no vuelve a Mis libros" }
if ((Count-Text "Por leer") -ne 1) { throw "El estado de lectura no se conserva al desarchivar" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows (archivados) superada"
