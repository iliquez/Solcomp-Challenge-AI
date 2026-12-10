<#
Tarea 5.5 - Verifica los indicadores del tablero: ejecuta las consultas DAX de powerbi/verificacion/pagina1.dax contra el
modelo semantico publicado y el calculo independiente en T-SQL de fabric/sql/metricas/03_verificacion_tablero.sql contra el
endpoint SQL de lh_gastos, compara fila por fila y ademas contrasta con la linea base de la carga inicial (tarea 3.6).
Solo lee. Sale con codigo 1 si hay alguna diferencia.

Requisitos: Azure CLI con `az login` en el tenant del reto y Windows PowerShell 5.1 (usa System.Data.SqlClient).
Uso (desde la raiz del repo, en Windows PowerShell):
  powershell -NoProfile -File .\scripts\verificar_tablero.ps1              # pagina 1: Desviaciones del presupuesto
  powershell -NoProfile -File .\scripts\verificar_tablero.ps1 -Pagina 2    # Gasto de Proveedores
  powershell -NoProfile -File .\scripts\verificar_tablero.ps1 -Pagina 3    # Que cambio con el incremental
  powershell -NoProfile -File .\scripts\verificar_tablero.ps1 -Pagina 4    # Observaciones
  powershell -NoProfile -File .\scripts\verificar_tablero.ps1 -Pagina 5    # TT Tendencia (tooltip oculto)
Las paginas se numeran en el orden del reporte sin contar Inicio, que no tiene datos. Cada una tiene su archivo DAX en
powerbi/verificacion/paginaN.dax y su calculo SQL en fabric/sql/metricas/ (03 a 07).
#>
param(
    [string]$Servidor = "en5zcnxv6hme7e6qx6gjpovnmy-3i62wl3kcmaupexrzgbvlk5tky.datawarehouse.fabric.microsoft.com",
    [string]$Base = "lh_gastos",
    [string]$WorkspaceId = "2fab3dda-136a-4701-92f1-c98355abb356",
    [string]$Modelo = "Control de Gastos",
    [ValidateSet(1, 2, 3, 4, 5)][int]$Pagina = 1
)
$ErrorActionPreference = "Stop"
$raiz = Join-Path $PSScriptRoot ".."
$utf8 = [System.Text.Encoding]::UTF8
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$archivoSql = "fabric\sql\metricas\" + @{ 1 = "03_verificacion_tablero.sql"; 2 = "04_verificacion_pagina2.sql"; 3 = "05_verificacion_pagina3.sql"; 4 = "06_verificacion_pagina4.sql"; 5 = "07_verificacion_pagina5.sql" }[$Pagina]
$archivoDax = "powerbi\verificacion\pagina$Pagina.dax"

# ---- 1. SQL ----
$tokSql = (az account get-access-token --resource https://database.windows.net/ --query accessToken -o tsv)
if (-not $tokSql) { throw "No se obtuvo token de SQL: ejecuta az login." }
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=tcp:$Servidor,1433;Database=$Base;Encrypt=True;Connection Timeout=60")
$cn.AccessToken = $tokSql
$cn.Open()
$sqlSets = New-Object System.Collections.ArrayList
$sqlCols = New-Object System.Collections.ArrayList
try {
    $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = 600
    $cmd.CommandText = [System.IO.File]::ReadAllText((Join-Path $raiz $archivoSql), $utf8)
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    $rd = $cmd.ExecuteReader()
    do {
        $cols = @(0..($rd.FieldCount - 1) | ForEach-Object { $rd.GetName($_) })
        $filas = New-Object System.Collections.ArrayList
        while ($rd.Read()) {
            $v = @(0..($rd.FieldCount - 1) | ForEach-Object { if ($rd.IsDBNull($_)) { $null } else { $rd.GetValue($_) } })
            [void]$filas.Add($v)
        }
        [void]$sqlCols.Add($cols); [void]$sqlSets.Add($filas)
    } while ($rd.NextResult())
    $rd.Close()
    Write-Host ("SQL: {0} resultados en {1:N1} s" -f $sqlSets.Count, $reloj.Elapsed.TotalSeconds)
} finally { $cn.Close() }

# ---- 2. DAX (Power BI REST, una consulta por llamada) ----
$tokPbi = (az account get-access-token --resource https://analysis.windows.net/powerbi/api --query accessToken -o tsv)
if (-not $tokPbi) { throw "No se obtuvo token de Power BI: ejecuta az login." }
$h = @{ Authorization = "Bearer $tokPbi" }
$base = "https://api.powerbi.com/v1.0/myorg/groups/$WorkspaceId/datasets"
$ds = (Invoke-RestMethod -Uri $base -Headers $h).value | Where-Object { $_.name -eq $Modelo } | Select-Object -First 1
if (-not $ds) { throw "No se encontro el modelo '$Modelo' en el workspace." }
$dax = [System.IO.File]::ReadAllText((Join-Path $raiz $archivoDax), $utf8)
$consultas = @($dax -split "(?m)^-- ###.*$" | Where-Object { $_ -match "EVALUATE" } | ForEach-Object { $_.Trim() })
if ($consultas.Count -ne $sqlSets.Count) { throw "Hay $($consultas.Count) consultas DAX y $($sqlSets.Count) resultados SQL." }
$daxSets = New-Object System.Collections.ArrayList
$reloj = [Diagnostics.Stopwatch]::StartNew()
foreach ($q in $consultas) {
    $body = @{ queries = @(@{ query = $q }); serializerSettings = @{ includeNulls = $true } } | ConvertTo-Json -Depth 5
    try {
        $r = Invoke-WebRequest -Method Post -Uri "$base/$($ds.id)/executeQueries" -Headers $h -ContentType "application/json; charset=utf-8" -Body ($utf8.GetBytes($body)) -UseBasicParsing
    } catch {
        throw ("Consulta DAX {0} fallo: {1}" -f ($daxSets.Count + 1), $_.ErrorDetails.Message)
    }
    $json = $utf8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json
    $filas = New-Object System.Collections.ArrayList
    foreach ($row in $json.results[0].tables[0].rows) {
        $v = @($row.PSObject.Properties | ForEach-Object { $_.Value })
        [void]$filas.Add($v)
    }
    [void]$daxSets.Add($filas)
}
Write-Host ("DAX: {0} consultas en {1:N1} s" -f $daxSets.Count, $reloj.Elapsed.TotalSeconds)

# ---- 3. Comparacion ----
if ($Pagina -eq 1) {
    $nombres = @("Indicadores de las tarjetas", "Gasto mensual por region", "Desviacion por sucursal", "Matriz de articulos", "Gasto y presupuesto por anio", "Gasto por region",
        "Partidas sobre su presupuesto y fecha de corte", "Comparacion con el anio anterior (2026)", "Aporte y desviacion relativa por sucursal",
        "Aporte y desviacion relativa por familia", "Mapa de calor familia por sucursal", "Cascada del presupuesto al gasto", "Partidas a revisar (prioridad, tendencia y razon)",
        "Conclusiones en texto")
    $claves = @(0, 2, 1, 1, 1, 1, 1, 0, 1, 1, 2, 1, 1, 0)
} elseif ($Pagina -eq 2) {
    $nombres = @("Indicadores de las tarjetas", "Los 15 proveedores con mas gasto", "Participacion por segmento", "Gasto por dia en 2026 y dia normal", "Curva de Pareto (100 grupos)", "Ejecucion, fecha de corte y textos de apoyo")
    $claves = @(0, 1, 1, 1, 1, 0)
} elseif ($Pagina -eq 3) {
    $nombres = @("Indicadores de las tarjetas", "Participacion por sucursal: meses completos contra mes parcial", "Gasto diario promedio por mes", "Gasto por dia en 2026 y dia normal", "Conclusion del incremental")
    $claves = @(0, 1, 1, 1, 0)
} elseif ($Pagina -eq 4) {
    $nombres = @("Indicadores de la tarjeta", "Tabla de observaciones")
    $claves = @(0, 6)
} else {
    $nombres = @("Gasto y presupuesto por mes", "Por sucursal y mes", "Por familia y mes", "Aporte a la desviacion por sucursal y por familia")
    $claves = @(1, 2, 2, 1)
}
function Convertir($x) { if ($null -eq $x) { return $null } if ($x -is [string]) { return $x } return [double]$x }
function Igual($a, $b, $tol) {
    if ($null -eq $a -and $null -eq $b) { return $true }
    if ($null -eq $a -or $null -eq $b) { return $false }
    if ($a -is [string] -or $b -is [string]) { return ([string]$a -ceq [string]$b) }
    return ([math]::Abs($a - $b) -le $tol)
}
$total = 0
for ($i = 0; $i -lt $sqlSets.Count; $i++) {
    $nk = $claves[$i]; $cols = $sqlCols[$i]
    $mapaSql = @{}; $mapaDax = @{}
    foreach ($f in $sqlSets[$i]) { $k = if ($nk -eq 0) { "fila" } else { (@(0..($nk - 1) | ForEach-Object { [string]$f[$_] }) -join "|") }; $mapaSql[$k] = $f }
    foreach ($f in $daxSets[$i]) { $k = if ($nk -eq 0) { "fila" } else { (@(0..($nk - 1) | ForEach-Object { [string]$f[$_] }) -join "|") }; $mapaDax[$k] = $f }
    $dif = 0; $solo = 0; $maxd = 0.0
    foreach ($k in $mapaSql.Keys) {
        if (-not $mapaDax.ContainsKey($k)) { $solo++; continue }
        $a = $mapaSql[$k]; $b = $mapaDax[$k]
        for ($j = $nk; $j -lt $cols.Count; $j++) {
            $tol = if ($cols[$j] -like "r_*") { 1e-6 } else { 0.005 }
            $x = Convertir $a[$j]; $y = Convertir $b[$j]
            if (-not (Igual $x $y $tol)) { $dif++; if ($null -ne $x -and $null -ne $y -and -not ($x -is [string]) -and -not ($y -is [string])) { $maxd = [math]::Max($maxd, [math]::Abs($x - $y)) } }
        }
    }
    $extra = @($mapaDax.Keys | Where-Object { -not $mapaSql.ContainsKey($_) }).Count
    $total += $dif + $solo + $extra
    $estado = if ($dif + $solo + $extra -eq 0) { "OK" } else { "FALLA" }
    Write-Host ("{0}. {1}: SQL {2} filas, DAX {3} filas, valores distintos {4}, solo en SQL {5}, solo en DAX {6}, dif max {7} -> {8}" -f ($i + 1), $nombres[$i], $mapaSql.Count, $mapaDax.Count, $dif, $solo, $extra, $maxd, $estado)
}

# ---- 4. Contraste con la linea base: carga inicial (3.6) para la pagina 1; incremental (4.1 y 4.2) para las paginas 2 y 3 ----
if ($Pagina -ge 4) { $base36 = @() }
elseif ($Pagina -eq 3) { $base36 = @(
    @{ n = "Lineas cargadas por el incremental (4.1)"; set = 0; clave = "fila"; col = 0; valor = 100000 },
    @{ n = "Documentos cargados por el incremental (4.1)"; set = 0; clave = "fila"; col = 1; valor = 25000 },
    @{ n = "Gasto vigente del incremental (4.2)"; set = 0; clave = "fila"; col = 3; valor = 125908162.45 }
) } elseif ($Pagina -eq 2) { $base36 = @(
    @{ n = "Proveedores con gasto"; set = 0; clave = "fila"; col = 0; valor = 2000 },
    @{ n = "Lineas cargadas por el incremental (4.1)"; set = 0; clave = "fila"; col = 3; valor = 100000 },
    @{ n = "Documentos cargados por el incremental (4.1)"; set = 0; clave = "fila"; col = 4; valor = 25000 },
    @{ n = "Gasto vigente del incremental (4.2)"; set = 0; clave = "fila"; col = 6; valor = 125908162.45 }
) } else { $base36 = @(
    @{ n = "Gasto vigente de la carga inicial"; set = 0; clave = "fila"; col = 0; valor = 5287281810.78 },
    @{ n = "Gasto vigente 2024"; set = 4; clave = "2024"; col = 1; valor = 1783826838.80 },
    @{ n = "Presupuesto 2024"; set = 4; clave = "2024"; col = 2; valor = 137970972.00 },
    @{ n = "Gasto vigente 2025"; set = 4; clave = "2025"; col = 1; valor = 1881861721.35 },
    @{ n = "Presupuesto 2025"; set = 4; clave = "2025"; col = 2; valor = 275941944.00 },
    @{ n = "Gasto vigente 2026 (enero a octubre)"; set = 4; clave = "2026"; col = 1; valor = 1621593250.63 },
    @{ n = "Presupuesto 2026 (enero a octubre)"; set = 4; clave = "2026"; col = 2; valor = 349293600.00 },
    @{ n = "Gasto vigente Metropolitana"; set = 5; clave = "Metropolitana"; col = 1; valor = 1320787938.92 },
    @{ n = "Gasto vigente Occidente"; set = 5; clave = "Occidente"; col = 1; valor = 1319770676.46 },
    @{ n = "Gasto vigente Oriente"; set = 5; clave = "Oriente"; col = 1; valor = 1322220998.15 },
    @{ n = "Gasto vigente Sur"; set = 5; clave = "Sur"; col = 1; valor = 1324502197.25 }
) }
$fallas36 = 0
foreach ($c in $base36) {
    $fila = $null
    foreach ($f in $daxSets[$c.set]) { $k = if ($c.clave -eq "fila") { "fila" } else { [string]$f[0] }; if ($k -eq $c.clave) { $fila = $f } }
    if ($null -eq $fila) { $est = "FALLA (sin fila)"; $fallas36++; $obt = "-" }
    else {
        $v = Convertir $fila[$c.col]; $obt = $v.ToString("N2", $inv)
        if (Igual $v $c.valor 0.005) { $est = "OK" } else { $est = "FALLA"; $fallas36++ }
    }
    Write-Host ("Linea base {0}: tablero {1}, linea base {2} -> {3}" -f $c.n, $obt, $c.valor.ToString("N2", $inv), $est)
}
$total += $fallas36
if ($total) { Write-Host "DIFERENCIAS: $total" -ForegroundColor Red; exit 1 } else { Write-Host "Sin diferencias." -ForegroundColor Green }
