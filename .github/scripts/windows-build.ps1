# Compila todos los productos en Windows. Si uno falla, publica como aviso de la
# ejecución qué producto era y las líneas útiles del error (también cuando es el
# compilador el que se cierra), para verlo sin descargar el log completo.
$productos = "Base", "Progreso", "Notas", "Valoraciones", "Categorias", "Estadisticas", "Prestamos", "FechasLectura", "Abandonados", "Exportar", "Favoritos", "Archivados", "Colecciones", "ObjetivoAnual", "Completo"

foreach ($producto in $productos) {
    Write-Host "=== $producto"
    $traits = @()
    if ($producto -ne "Base") { $traits = @("--traits", $producto) }
    swift build --product inkd @traits 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath build-log.txt
    if ($LASTEXITCODE -eq 0) { continue }

    # Del volcado del compilador interesan las líneas numeradas («3. While … (at fichero:línea)»),
    # no la línea de argumentos ni las direcciones de memoria.
    $utiles = Get-Content build-log.txt |
        Where-Object { $_ -match 'error:|Assertion failed|While |^\s*\d+\.\s|Stack dump' -and $_ -notmatch 'Program arguments' } |
        Select-Object -Unique -First 40 |
        ForEach-Object { if ($_.Length -gt 300) { $_.Substring(0, 300) } else { $_ } }
    $mensaje = ("Falla el producto $producto`n" + ($utiles -join "`n")) -replace '%', '%25' -replace "`r", '' -replace "`n", '%0A'
    Write-Host "::error title=Compilacion en Windows::$mensaje"
    exit 1
}
