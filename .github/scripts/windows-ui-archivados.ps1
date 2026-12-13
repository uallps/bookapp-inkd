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

# Windows dibuja el contenido de forma asíncrona: tras navegar o cambiar un ajuste,
# los controles pueden tardar un momento en aparecer o desaparecer.
function Wait-Until {
    param([scriptblock]$Condition, [int]$TimeoutSeconds = 10)
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    do {
        if (& $Condition) { return $true }
        Start-Sleep -Milliseconds 250
    } while ((Get-Date) -lt $deadline)
    return [bool](& $Condition)
}

function Wait-Text([string]$text, [int]$TimeoutSeconds = 10) {
    Wait-Until -TimeoutSeconds $TimeoutSeconds -Condition { (Count-Text $text) -eq 1 }
}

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
# ventana. Win32 lo mide por su texto (96x33), no por el ancho de la lista, así que
# se localiza por su posición: es el segundo botón entre el último campo de «Nuevo
# libro» y la cabecera «Mis libros». El primero es «Añadir libro». Exigir el segundo
# evita confundirlos cuando Archivados está desactivado y solo queda el primero.
function Get-ArchivadosButton {
    $controls = @(Get-Controls $w)
    $lastEdit = $controls | Where-Object { $_.Class -eq "Edit" } |
        Sort-Object Y | Select-Object -Last 1
    $booksHeader = $controls | Where-Object { $_.Text -eq "Mis libros" } |
        Sort-Object Y | Select-Object -First 1
    if (-not $lastEdit -or -not $booksHeader) { return $null }

    $buttons = @($controls | Where-Object {
        $_.Class -eq "SwiftUID2DSurface" -and
        $_.W -ge 40 -and $_.H -ge 20 -and $_.H -le 120 -and
        $_.Y -ge ($lastEdit.Y + $lastEdit.H) -and
        ($_.Y + $_.H) -le $booksHeader.Y
    } | Sort-Object Y)
    if ($buttons.Count -lt 2) { return $null }
    return $buttons[1]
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
    # En pantallas Win32 estrechas, el botón puede sobresalir del contenedor y quedar
    # recortado por la derecha. Pulsar a un cuarto de su ancho evita que el centro
    # calculado caiga fuera de la parte visible.
    Click-At ($b.X + [int]($b.W / 4)) ($b.Y + [int]($b.H / 2))
}

$app = Start-App "$bin\inkd.exe" "archivados"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "archivados-1-inicio"
if (-not (Wait-Until -TimeoutSeconds 15 -Condition {
    (Count-Text "El principito") -eq 1 -and [bool](Get-ArchivadosButton)
})) {
    Snap $w "archivados-1-inicio-timeout"
    throw "No se ve el botón Archivados"
}
if ((Count-Text "No hay libros archivados.") -ne 0) { throw "La lista archivada no debe estar incrustada en Mis libros" }
if ((Count-Text "El principito") -ne 1) { throw "El principito debería estar en Mis libros" }

# El botón abre una pantalla independiente; vacía al principio.
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir la pantalla Archivados" }
if (-not (Wait-Until -Condition {
    (Count-Text "No hay libros archivados.") -eq 1 -and (Count-Text "El principito") -eq 0
})) {
    Snap $w "archivados-2-pantalla-vacia-timeout"
    throw "La pantalla Archivados no terminó de abrirse vacía"
}
Snap $w "archivados-2-pantalla-vacia"
if ((Count-Text "No hay libros archivados.") -ne 1) { throw "La pantalla Archivados debería estar vacía" }
if ((Count-Text "El principito") -ne 0) { throw "La pantalla vacía no debe mostrar libros" }
Back-To-List
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 1 -and (Count-Text "No hay libros archivados.") -eq 0
})) {
    Snap $w "archivados-3-vuelta-a-mis-libros-timeout"
    throw "No se volvió a Mis libros"
}
Snap $w "archivados-3-vuelta-a-mis-libros"
if ((Count-Text "El principito") -ne 1) { throw "Volver no debe alterar Mis libros" }

# Archivar desde el detalle.
if (-not (Click-Text $w "El principito")) { throw "No está la fila El principito" }
if (-not (Wait-Until -Condition {
    @(Get-Controls $w | Where-Object { $_.Text -like "Archivarlo lo oculta*" }).Count -eq 1
})) {
    Snap $w "archivados-4-detalle-timeout"
    throw "El detalle no terminó de abrirse"
}
Snap $w "archivados-4-detalle"
$caption = Get-Controls $w | Where-Object { $_.Text -like "Archivarlo lo oculta*" } | Select-Object -First 1
if (-not $caption) { throw "El detalle no explica qué hace archivar" }
Click-ButtonBelow $caption
if (-not (Wait-Text "Este libro está archivado y no aparece en la biblioteca principal.")) {
    Snap $w "archivados-5-detalle-archivado-timeout"
    throw "El detalle no muestra el libro como archivado"
}
Snap $w "archivados-5-detalle-archivado"
if ((Count-Text "Este libro está archivado y no aparece en la biblioteca principal.") -ne 1) {
    throw "El detalle no muestra el libro como archivado"
}
Back-To-List
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 0 -and
    (Count-Text "Cien años de soledad") -eq 1 -and
    (Count-Text "El nombre del viento") -eq 1
})) {
    Snap $w "archivados-6-lista-sin-archivado-timeout"
    throw "La lista no terminó de ocultar el libro archivado"
}
Snap $w "archivados-6-lista-sin-archivado"
if ((Count-Text "El principito") -ne 0) { throw "El libro archivado no debe seguir en Mis libros" }
if ((Count-Text "Cien años de soledad") -ne 1) { throw "Falta un libro no archivado" }
if ((Count-Text "El nombre del viento") -ne 1) { throw "Falta un libro no archivado" }

# La pantalla propia muestra el libro archivado.
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir la pantalla Archivados" }
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 1 -and (Count-Text "Por leer") -eq 1
})) {
    Snap $w "archivados-7-pantalla-con-libro-timeout"
    throw "La pantalla Archivados no terminó de mostrar el libro"
}
Snap $w "archivados-7-pantalla-con-libro"
if ((Count-Text "El principito") -ne 1) { throw "El libro archivado no aparece en su pantalla" }
if ((Count-Text "Por leer") -ne 1) { throw "El libro archivado conserva su estado de lectura" }
Back-To-List
if (-not (Wait-Until -Condition {
    (Count-Text "Cien años de soledad") -eq 1 -and (Count-Text "El principito") -eq 0
})) {
    Snap $w "archivados-7-vuelta-timeout"
    throw "No se volvió a Mis libros desde la pantalla Archivados"
}

# La marca sobrevive al reinicio y no cambia el estado de lectura.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "archivados2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
if (-not (Wait-Until -TimeoutSeconds 15 -Condition {
    (Count-Text "El principito") -eq 0 -and
    (Count-Text "Cien años de soledad") -eq 1 -and
    [bool](Get-ArchivadosButton)
})) {
    Snap $w "archivados-8-tras-reiniciar-timeout"
    throw "Tras reiniciar no se conservó el archivado"
}
Snap $w "archivados-8-tras-reiniciar"
if ((Count-Text "El principito") -ne 0) { throw "El archivado reaparece en Mis libros al reiniciar" }
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir Archivados tras reiniciar" }
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 1 -and (Count-Text "Por leer") -eq 1
})) {
    Snap $w "archivados-9-archivado-tras-reiniciar-timeout"
    throw "No se conserva el libro archivado"
}
Snap $w "archivados-9-archivado-tras-reiniciar"
if ((Count-Text "El principito") -ne 1) { throw "No se conserva el libro archivado" }
if ((Count-Text "Por leer") -ne 1) { throw "El archivado no conserva su estado de lectura" }
Back-To-List
if (-not (Wait-Until -Condition {
    (Count-Text "Cien años de soledad") -eq 1 -and (Count-Text "El principito") -eq 0
})) {
    Snap $w "archivados-9-vuelta-timeout"
    throw "No se volvió a Mis libros tras reiniciar"
}

# Ocultar Archivados muestra todos los libros sin borrar la marca.
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
if (-not (Wait-Text "Mostrar archivados")) {
    Snap $w "archivados-10-ajustes-timeout"
    throw "No terminó de aparecer el ajuste de Archivados"
}
Snap $w "archivados-10-ajustes"
if ((Count-Text "Mostrar archivados") -ne 1) { throw "No está el ajuste de Archivados" }
if (-not (Click-Text $w "Mostrar archivados")) { throw "No se puede desactivar Archivados" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 1 -and -not (Get-ArchivadosButton)
})) {
    Snap $w "archivados-11-desactivado-timeout"
    throw "No se aplicó el ajuste de Archivados"
}
Snap $w "archivados-11-desactivado"
if (Get-ArchivadosButton) { throw "El botón sigue visible con Archivados apagado" }
if ((Count-Text "El principito") -ne 1) { throw "El libro archivado debería volver a Mis libros" }

# El ajuste se conserva y, al reactivarlo, la marca guardada vuelve a ocultarlo.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\inkd.exe" "archivados3"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
if (-not (Wait-Until -TimeoutSeconds 15 -Condition {
    (Count-Text "El principito") -eq 1 -and -not (Get-ArchivadosButton)
})) {
    Snap $w "archivados-11-reinicio-desactivado-timeout"
    throw "No se conserva el ajuste de Archivados"
}
if (Get-ArchivadosButton) { throw "No se conserva el ajuste de Archivados" }
if ((Count-Text "El principito") -ne 1) { throw "El ajuste apagado debe mostrar todos los libros" }
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
if (-not (Wait-Text "Mostrar archivados")) {
    Snap $w "archivados-12-reactivado-timeout"
    throw "No terminó de aparecer el ajuste de Archivados"
}
if (-not (Click-Text $w "Mostrar archivados")) { throw "No se puede volver a activar Archivados" }
if (-not (Click-Sidebar "Biblioteca")) { throw "No está Biblioteca en la barra lateral" }
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 0 -and [bool](Get-ArchivadosButton)
})) {
    Snap $w "archivados-12-reactivado-timeout"
    throw "No se volvió a activar Archivados"
}
Snap $w "archivados-12-reactivado"
if (-not (Get-ArchivadosButton)) { throw "No vuelve el botón Archivados" }
if ((Count-Text "El principito") -ne 0) { throw "No se conserva la marca al reactivar" }

# Desarchivar actualiza la pantalla al momento y devuelve el libro a Mis libros.
if (-not (Click-ArchivadosButton)) { throw "No se puede abrir Archivados" }
if (-not (Wait-Until -Condition { (Count-Text "El principito") -eq 1 })) {
    Snap $w "archivados-13-pantalla-antes-de-desarchivar-timeout"
    throw "No se abrió la pantalla con el libro archivado"
}
Snap $w "archivados-13-pantalla-antes-de-desarchivar"
Click-RightAction "El principito"
if (-not (Wait-Until -Condition {
    (Count-Text "No hay libros archivados.") -eq 1 -and
    (Count-Text "El principito") -eq 0
})) {
    Snap $w "archivados-14-desarchivado-inmediato-timeout"
    throw "La pantalla no se actualiza al desarchivar"
}
Snap $w "archivados-14-desarchivado-inmediato"
if ((Count-Text "No hay libros archivados.") -ne 1) { throw "La pantalla no se actualiza al desarchivar" }
if ((Count-Text "El principito") -ne 0) { throw "La fila desarchivada sigue en la pantalla" }
Back-To-List
if (-not (Wait-Until -Condition {
    (Count-Text "El principito") -eq 1 -and (Count-Text "Por leer") -eq 1
})) {
    Snap $w "archivados-15-de-vuelta-en-mis-libros-timeout"
    throw "El principito no vuelve a Mis libros"
}
Snap $w "archivados-15-de-vuelta-en-mis-libros"
if ((Count-Text "El principito") -ne 1) { throw "El principito no vuelve a Mis libros" }
if ((Count-Text "Por leer") -ne 1) { throw "El estado de lectura no se conserva al desarchivar" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows (archivados) superada"
