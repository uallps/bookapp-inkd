# Prueba de interfaz en Windows de Archivo (trait Archivo): archivar desde el detalle,
# consultar y desarchivar en la sección, conservar la marca al reiniciar y al ocultar
# la característica sin borrar archive.json.
. "$PSScriptRoot/ui.ps1"
swift build --product inkd --traits Archivo | Out-Null
$bin = swift build --product inkd --traits Archivo --show-bin-path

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

$app = Start-App "$bin\inkd.exe" "archivo"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "archivo-1-inicio"
if ((Count-Text "Archivo") -ne 1) { throw "No se ve la sección Archivo" }
if ((Count-Text "No hay libros archivados.") -ne 1) { throw "La sección Archivo debería estar vacía" }
if ((Count-Text "El principito") -ne 1) { throw "El principito debería estar en Mis libros" }

# Archivar desde el detalle.
if (-not (Click-Text $w "El principito")) { throw "No está la fila El principito" }
Snap $w "archivo-2-detalle"
$caption = Get-Controls $w | Where-Object { $_.Text -like "Archivarlo lo oculta*" } | Select-Object -First 1
if (-not $caption) { throw "El detalle no explica qué hace archivar" }
Click-ButtonBelow $caption
Snap $w "archivo-3-detalle-archivado"
if ((Count-Text "Este libro está archivado y no aparece en la biblioteca principal.") -ne 1) {
    throw "El detalle no muestra el libro como archivado"
}
Back-To-List
Snap $w "archivo-4-lista"
if ((Count-Text "El principito") -ne 1) { throw "El libro archivado no aparece en su sección" }
if ((Count-Text "Cien años de soledad") -ne 1) { throw "Falta un libro no archivado" }
if ((Count-Text "El nombre del viento") -ne 1) { throw "Falta un libro no archivado" }

# La marca sobrevive al reinicio y no cambia el estado de lectura.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "archivo2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
Snap $w "archivo-5-tras-reiniciar"
if ((Count-Text "El principito") -ne 1) { throw "No se conserva el libro archivado" }
if ((Count-Text "Por leer") -ne 1) { throw "El archivado no conserva su estado de lectura" }

# Ocultar Archivo muestra todos los libros sin borrar la marca.
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
Snap $w "archivo-6-ajustes"
if ((Count-Text "Mostrar archivo") -ne 1) { throw "No está el ajuste de Archivo" }
if (-not (Click-Text $w "Mostrar archivo")) { throw "No se puede desactivar Archivo" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
Snap $w "archivo-7-desactivado"
if ((Count-Text "Archivo") -ne 0) { throw "La sección sigue visible con Archivo apagado" }
if ((Count-Text "El principito") -ne 1) { throw "El libro archivado debería volver a Mis libros" }

# El ajuste se conserva y, al reactivarlo, la marca guardada vuelve a ocultarlo.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "archivo3"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
if ((Count-Text "Archivo") -ne 0) { throw "No se conserva el ajuste de Archivo" }
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
if (-not (Click-Text $w "Mostrar archivo")) { throw "No se puede volver a activar Archivo" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
Snap $w "archivo-8-reactivado"
if ((Count-Text "Archivo") -ne 1) { throw "No vuelve la sección Archivo" }
if ((Count-Text "El principito") -ne 1) { throw "No se conserva la marca al reactivar" }

# Desarchivar devuelve el libro a Mis libros y deja la sección vacía.
Click-RightAction "El principito"
Snap $w "archivo-9-desarchivado"
if ((Count-Text "No hay libros archivados.") -ne 1) { throw "La sección no queda vacía" }
if ((Count-Text "El principito") -ne 1) { throw "El principito no vuelve a Mis libros" }
if ((Count-Text "Por leer") -ne 1) { throw "El estado de lectura no se conserva al desarchivar" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows (archivo) superada"
