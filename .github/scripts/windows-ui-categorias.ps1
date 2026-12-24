# Prueba de interfaz en Windows de F3 Categorías (trait Categorias): la categoría en la
# fila, el filtro encima de la lista y la sección del detalle, que ahora aporta el plugin.
. "$PSScriptRoot/ui.ps1"
swift build --product inkd --traits Categorias | Out-Null
$bin = swift build --product inkd --traits Categorias --show-bin-path

# Empezar sin datos ni ajustes guardados (¡en local borra tu biblioteca de Documentos!).
foreach ($f in "books", "notes", "categories", "loans", "reading-dates", "abandoned", "favorites", "archive") {
    Remove-Item (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "$f.json") -ErrorAction SilentlyContinue
}
Remove-Item (Join-Path $env:LOCALAPPDATA "inkd.exe.plist") -ErrorAction SilentlyContinue

function Count-Text([string]$text) { @(Get-Controls $w | Where-Object { $_.Text -eq $text }).Count }

$app = Start-App "$bin\inkd.exe" "categorias"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "categorias-1-inicio"
if ((Count-Text "Filtrar por categoría") -ne 1) { throw "No se ve el filtro de categorías" }
if ((Count-Text "Fantasía") -lt 1) { throw "No se ve la categoría de ejemplo" }

# El detalle muestra la sección del plugin y su campo (el 3.º: título, autor, categoría).
if (-not (Click-Text $w "El principito")) { throw "No está la fila El principito" }
Snap $w "categorias-2-detalle"
if ((Count-Text "Categoría") -lt 1) { throw "El detalle no muestra la sección Categoría" }
$edits = @(Get-Controls $w | Where-Object { $_.Class -eq "Edit" } | Sort-Object Y)
if ($edits.Count -lt 3) { throw "No está el campo de categoría" }
$campo = $edits[2]
Click-At ($campo.X + [int]($campo.W / 2)) ($campo.Y + [int]($campo.H / 2))
Send-Text "Novela"; Snap $w "categorias-3-escrita"
if (-not (Click-Text $w "← Back")) { if (-not (Click-Text $w "Back")) { throw "No hay botón para volver" } }
Snap $w "categorias-4-lista"
if ((Count-Text "Novela") -lt 1) { throw "La lista no muestra la categoría nueva" }

# Al volver a abrir se conserva (categories.json).
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "categorias2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
Snap $w "categorias-5-tras-reiniciar"
if ((Count-Text "Novela") -lt 1) { throw "No se ha conservado la categoría" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows (categorías) superada"
