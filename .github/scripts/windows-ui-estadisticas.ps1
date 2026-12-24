# Prueba de interfaz en Windows de F5 Estadísticas (trait Estadisticas): total de
# libros, recuento por estado, actualización al cambiar la biblioteca y ajuste.
. "$PSScriptRoot/ui.ps1"
$traits = "Estadisticas"
swift build --product inkd --traits $traits | Out-Null
$bin = swift build --product inkd --traits $traits --show-bin-path

# Empezar sin datos ni ajustes guardados (¡en local borra tu biblioteca de Documentos!).
foreach ($f in "books", "notes", "categories", "loans", "reading-dates", "abandoned", "favorites", "archive") {
    Remove-Item (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "$f.json") -ErrorAction SilentlyContinue
}
Remove-Item (Join-Path $env:LOCALAPPDATA "inkd.exe.plist") -ErrorAction SilentlyContinue

function Count-Text([string]$text) { @(Get-Controls $w | Where-Object { $_.Text -eq $text }).Count }
function Count-Like([string]$pattern) { @(Get-Controls $w | Where-Object { $_.Text -like $pattern }).Count }

# Clic en el botón de marcar de una fila: el botón pequeño (24 px) a la izquierda del título.
function Click-Toggle([string]$title) {
    $c = Get-Controls $w | Where-Object { $_.Text -eq $title } | Select-Object -First 1
    if (-not $c) { throw "No hay una fila '$title'" }
    $b = Get-Controls $w | Where-Object { $_.Class -eq "SwiftUICustomButton" -and $_.W -le 32 -and $_.X -lt $c.X } |
        Sort-Object { [math]::Abs(($_.Y + $_.H / 2) - ($c.Y + $c.H / 2)) } | Select-Object -First 1
    if (-not $b) { throw "No hay botón de marcar junto a '$title'" }
    Click-At ($b.X + [int]($b.W / 2)) ($b.Y + [int]($b.H / 2))
}

# Clic en «Añadir libro»: primer botón dibujado debajo del último campo de texto.
function Click-AddButton {
    $last = Get-Controls $w | Where-Object { $_.Class -eq "Edit" } | Sort-Object Y | Select-Object -Last 1
    if (-not $last) { return $false }
    $b = Get-Controls $w | Where-Object { $_.Class -eq "SwiftUID2DSurface" -and $_.Y -ge ($last.Y + $last.H) } |
        Sort-Object Y | Select-Object -First 1
    if (-not $b) { return $false }
    Click-At ($b.X + [int]($b.W / 2)) ($b.Y + [int]($b.H / 2))
    return $true
}

function Click-Sidebar([string]$text) {
    $c = Get-Controls $w | Where-Object { $_.Text -eq $text -or $_.Text -like "* $text" } |
        Sort-Object X | Select-Object -First 1
    if (-not $c) { return $false }
    Click-At ($c.X + [int]($c.W / 2)) ($c.Y + [int]($c.H / 2))
    return $true
}

$app = Start-App "$bin\inkd.exe" "estadisticas"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "estadisticas-1-inicio"
if ((Count-Text "Estadísticas") -ne 1) { throw "No se ve la sección Estadísticas" }
if ((Count-Text "Total de libros: 3") -ne 1) { throw "El total inicial debería ser 3" }
if ((Count-Text "Por leer: 1") -ne 1) { throw "El recuento inicial de Por leer debería ser 1" }
if ((Count-Text "Leyendo: 1") -ne 1) { throw "El recuento inicial de Leyendo debería ser 1" }
if ((Count-Text "Leído: 1") -ne 1) { throw "El recuento inicial de Leído debería ser 1" }

# El principito pasa de Por leer a Leyendo: se mueve una unidad, no cambia el total.
Click-Toggle "El principito"; Snap $w "estadisticas-2-estado-cambiado"
if ((Count-Text "Total de libros: 3") -ne 1) { throw "El cambio de estado no debe alterar el total" }
if ((Count-Text "Por leer: 0") -ne 1) { throw "Por leer debería quedar a cero" }
if ((Count-Text "Leyendo: 2") -ne 1) { throw "Leyendo debería pasar a dos" }

# Alta: el total sube y el libro nuevo entra en Por leer.
if (-not (Click-Class $w "Edit")) { throw "No está el formulario de alta" }
Send-Text "Dune"
if (-not (Click-AddButton)) { throw "No está el botón Añadir libro" }
Snap $w "estadisticas-3-libro-anadido"
if ((Count-Text "Total de libros: 4") -ne 1) { throw "El total debería ser 4 tras añadir Dune" }
if ((Count-Text "Por leer: 1") -ne 1) { throw "Por leer debería volver a uno" }

# Al volver a abrir se conservan los libros y, con ellos, las estadísticas.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "estadisticas2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
Snap $w "estadisticas-4-tras-reiniciar"
if ((Count-Text "Total de libros: 4") -ne 1) { throw "No se ha conservado el total" }
if ((Count-Text "Leyendo: 2") -ne 1) { throw "No se han conservado los estados" }

# Ajustes: el plugin se puede ocultar y volver a mostrar.
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
Snap $w "estadisticas-5-ajustes"
if ((Count-Text "Mostrar estadísticas") -ne 1) { throw "No está el ajuste de estadísticas" }
if (-not (Click-Text $w "Mostrar estadísticas")) { throw "No se puede ocultar desde Ajustes" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
Snap $w "estadisticas-6-ocultas"
if ((Count-Like "Total de libros: *") -ne 0) { throw "Las estadísticas siguen visibles con el ajuste apagado" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows (estadísticas) superada"