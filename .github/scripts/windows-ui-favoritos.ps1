# Prueba de interfaz en Windows de Favoritos (trait Favoritos): marcado en el detalle,
# filtro de la biblioteca, persistencia y ajuste para ocultar la característica.
. "$PSScriptRoot/ui.ps1"
swift build --product inkd --traits Favoritos | Out-Null
$bin = swift build --product inkd --traits Favoritos --show-bin-path

# Empezar sin datos ni ajustes guardados (¡en local borra tu biblioteca de Documentos!).
foreach ($f in "books", "notes", "categories", "loans", "reading-dates", "abandoned", "favorites", "archive") {
    Remove-Item (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "$f.json") -ErrorAction SilentlyContinue
}
Remove-Item (Join-Path $env:LOCALAPPDATA "inkd.exe.plist") -ErrorAction SilentlyContinue

function Count-Text([string]$text) { @(Get-Controls $w | Where-Object { $_.Text -eq $text }).Count }
function Count-Like([string]$pattern) { @(Get-Controls $w | Where-Object { $_.Text -like $pattern }).Count }

# Clic en una opción de la barra lateral: el texto más a la izquierda con ese nombre.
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

$app = Start-App "$bin\inkd.exe" "favoritos"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "favoritos-1-inicio"
if ((Count-Text "Filtrar por favoritos") -ne 1) { throw "No se ve el filtro de favoritos" }
if ((Count-Text "Solo favoritos") -ne 1) { throw "No se ve el interruptor Solo favoritos" }
if ((Count-Text "Favorito") -ne 1) { throw "El libro de ejemplo debería ser favorito" }
if ((Count-Text "Marcar como favorito") -ne 2) { throw "Deberían verse dos libros sin marcar" }

# Marcar El principito desde el detalle.
if (-not (Click-Text $w "El principito")) { throw "No está la fila El principito" }
Snap $w "favoritos-2-detalle"
if ((Count-Text "Favoritos") -lt 1) { throw "El detalle no muestra la sección Favoritos" }
if (-not (Click-Text $w "Favorito")) { throw "No está el interruptor Favorito del detalle" }
Snap $w "favoritos-3-marcado"
Back-To-List
Snap $w "favoritos-4-lista"

# El filtro deja los dos favoritos y oculta el libro sin marcar.
if (-not (Click-Text $w "Solo favoritos")) { throw "No se puede activar Solo favoritos" }
Snap $w "favoritos-5-filtrados"
if ((Count-Text "El nombre del viento") -ne 1) { throw "Falta el favorito de ejemplo" }
if ((Count-Text "El principito") -ne 1) { throw "Falta el favorito recién marcado" }
if ((Count-Text "Cien años de soledad") -ne 0) { throw "El filtro no ha ocultado el libro no favorito" }

# Al volver a abrir se conservan los favoritos.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "favoritos2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
Snap $w "favoritos-6-tras-reiniciar"
if (-not (Click-Text $w "Solo favoritos")) { throw "No se puede volver a activar el filtro" }
Snap $w "favoritos-7-filtrados-tras-reiniciar"
if ((Count-Text "El nombre del viento") -ne 1) { throw "No se ha conservado el favorito de ejemplo" }
if ((Count-Text "El principito") -ne 1) { throw "No se ha conservado el favorito marcado" }

# Desmarcar desde el detalle con el filtro activo: el libro deja de aparecer.
if (-not (Click-Text $w "El nombre del viento")) { throw "No está la fila El nombre del viento" }
if (-not (Click-Text $w "Favorito")) { throw "No está el interruptor Favorito" }
Back-To-List
Snap $w "favoritos-8-desmarcado"
if ((Count-Text "El nombre del viento") -ne 0) { throw "El libro desmarcado sigue en el filtro" }
if ((Count-Text "El principito") -ne 1) { throw "El otro favorito debería seguir visible" }

# Ajustes: ocultar la característica quita filtro y marcas de la lista, sin borrar datos.
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
Snap $w "favoritos-9-ajustes"
if ((Count-Text "Mostrar favoritos") -ne 1) { throw "No está el ajuste de favoritos" }
if (-not (Click-Text $w "Mostrar favoritos")) { throw "No se puede ocultar Favoritos" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
Snap $w "favoritos-10-ocultos"
if ((Count-Text "Solo favoritos") -ne 0) { throw "El filtro sigue visible con el ajuste apagado" }
if ((Count-Like "Favorito*") -ne 0) { throw "Las marcas siguen visibles con el ajuste apagado" }
if ((Count-Text "Cien años de soledad") -ne 1) { throw "Deberían verse todos los libros" }

# Al volver a abrir se conserva el ajuste; al reactivarlo sigue el favorito guardado.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "favoritos3"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
if ((Count-Text "Solo favoritos") -ne 0) { throw "No se ha conservado el ajuste de favoritos" }
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
if (-not (Click-Text $w "Mostrar favoritos")) { throw "No se puede volver a mostrar Favoritos" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
if (-not (Click-Text $w "Solo favoritos")) { throw "No se puede activar el filtro al reactivar" }
Snap $w "favoritos-11-reactivado"
if ((Count-Text "El principito") -ne 1) { throw "No se ha conservado el favorito al desactivar y reactivar" }
if ((Count-Text "El nombre del viento") -ne 0) { throw "El libro desmarcado no debería volver" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows (favoritos) superada"
