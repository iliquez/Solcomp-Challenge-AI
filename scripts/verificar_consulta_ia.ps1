<#
Tarea 7.4 - Verifica la consulta con IA (7.3) en dos partes. Solo lee.
  A. Cada resultado de las 5 consultas agregadas (fabric/sql/consultas/0N_*.sql, ejecutadas en el endpoint SQL de
     lh_gastos) contra un calculo independiente con las medidas del modelo semantico publicado
     (powerbi/verificacion/consultas_ia.dax), columna por columna. La tolerancia es la mitad de la ultima cifra que
     redondea el SQL; los conteos y textos deben ser iguales.
  B. Cada cifra que Claude escribio en sus respuestas (evidence/resultados_pruebas/7.3-consulta-ia.md) contra el JSON de
     la corrida que cito (7.3-corridas/pregunta-N.json), con el mismo redondeo con que la escribio. Ademas comprueba que
     esas corridas siguen dando lo mismo que el SQL de hoy.
Sale con codigo 1 si hay alguna diferencia.

Requisitos: Azure CLI con `az login` y Windows PowerShell 5.1 (usa System.Data.SqlClient).
Uso (desde la raiz del repo):
  powershell -NoProfile -File .\scripts\verificar_consulta_ia.ps1
#>
param(
    [string]$Servidor = "en5zcnxv6hme7e6qx6gjpovnmy-3i62wl3kcmaupexrzgbvlk5tky.datawarehouse.fabric.microsoft.com",
    [string]$Base = "lh_gastos",
    [string]$WorkspaceId = "2fab3dda-136a-4701-92f1-c98355abb356",
    [string]$Modelo = "Control de Gastos",
    [string]$Corridas = "evidence\resultados_pruebas\7.3-corridas"
)
$ErrorActionPreference = "Stop"
$raiz = Join-Path $PSScriptRoot ".."
$utf8 = [System.Text.Encoding]::UTF8
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$fallas = 0

# ---- SQL: las 5 consultas, conservando la escala de los decimales para saber cuanto redondea cada columna ----
$tokSql = (az account get-access-token --resource https://database.windows.net/ --query accessToken -o tsv)
if (-not $tokSql) { throw "No se obtuvo token de SQL: ejecuta az login." }
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=tcp:$Servidor,1433;Database=$Base;Encrypt=True;Connection Timeout=60")
$cn.AccessToken = $tokSql
$cn.Open()
$sqlSets = @{}       # "1a" -> @{ cols; filas (lista de hashtables) }
$reloj = [Diagnostics.Stopwatch]::StartNew()
try {
    foreach ($n in 1..5) {
        $f = Get-ChildItem (Join-Path $raiz "fabric\sql\consultas") -Filter ("{0:D2}_*.sql" -f $n) | Select-Object -First 1
        $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = 300
        $cmd.CommandText = [System.IO.File]::ReadAllText($f.FullName, $utf8)
        $rd = $cmd.ExecuteReader(); $k = 0
        do {
            $cols = @(0..($rd.FieldCount - 1) | ForEach-Object { $rd.GetName($_) })
            $filas = New-Object System.Collections.ArrayList
            while ($rd.Read()) {
                $h = @{}
                for ($j = 0; $j -lt $rd.FieldCount; $j++) { $h[$cols[$j]] = if ($rd.IsDBNull($j)) { $null } else { $rd.GetValue($j) } }
                [void]$filas.Add($h)
            }
            $sqlSets["$n" + [char](97 + $k)] = @{ cols = $cols; filas = $filas }
            $k++
        } while ($rd.NextResult())
        $rd.Close()
    }
} finally { $cn.Close() }
Write-Host ("SQL: {0} resultados en {1:N1} s" -f $sqlSets.Count, $reloj.Elapsed.TotalSeconds)

# ---- DAX: el calculo independiente con las medidas del modelo ----
$tokPbi = (az account get-access-token --resource https://analysis.windows.net/powerbi/api --query accessToken -o tsv)
$hPbi = @{ Authorization = "Bearer $tokPbi" }
$baseUrl = "https://api.powerbi.com/v1.0/myorg/groups/$WorkspaceId/datasets"
$ds = (Invoke-RestMethod -Uri $baseUrl -Headers $hPbi).value | Where-Object { $_.name -eq $Modelo } | Select-Object -First 1
$daxTxt = [System.IO.File]::ReadAllText((Join-Path $raiz "powerbi\verificacion\consultas_ia.dax"), $utf8)
$bloques = [regex]::Split($daxTxt, '(?m)^-- ### (\w+)\s*$')
$daxSets = @{}
$reloj = [Diagnostics.Stopwatch]::StartNew()
for ($i = 1; $i -lt $bloques.Count; $i += 2) {
    $id = $bloques[$i]; $q = $bloques[$i + 1].Trim()
    $body = @{ queries = @(@{ query = $q }); serializerSettings = @{ includeNulls = $true } } | ConvertTo-Json -Depth 5
    try { $r = Invoke-WebRequest -Method Post -Uri "$baseUrl/$($ds.id)/executeQueries" -Headers $hPbi -ContentType "application/json; charset=utf-8" -Body ($utf8.GetBytes($body)) -UseBasicParsing }
    catch { throw ("Consulta DAX {0} fallo: {1}" -f $id, $_.ErrorDetails.Message) }
    $rows = ($utf8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json).results[0].tables[0].rows
    $filas = New-Object System.Collections.ArrayList
    $cols = $null
    foreach ($row in $rows) {
        $h = [ordered]@{}
        foreach ($p in $row.PSObject.Properties) { $h[($p.Name -replace '^\[|\]$', '')] = $p.Value }
        if (-not $cols) { $cols = @($h.Keys) }
        [void]$filas.Add($h)
    }
    $daxSets[$id] = @{ cols = $cols; filas = $filas }
}
Write-Host ("DAX: {0} consultas en {1:N1} s" -f $daxSets.Count, $reloj.Elapsed.TotalSeconds)

# ---- A. SQL contra el modelo ----
function Escala($v) { if ($v -is [decimal]) { return ([System.Decimal]::GetBits($v)[3] -shr 16) -band 0xFF } return $null }
Write-Host "`nA. Consultas agregadas contra las medidas del modelo"
foreach ($id in ($daxSets.Keys | Sort-Object)) {
    $s = $sqlSets[$id]; $d = $daxSets[$id]
    $llave = $d.cols[0]
    $mapaS = @{}; $mapaD = @{}
    foreach ($f in $s.filas) { $k = if ($llave -eq "fila") { "fila" } else { [string]$f[$llave] }; $mapaS[$k] = $f }
    foreach ($f in $d.filas) { $k = if ($llave -eq "fila") { "fila" } else { [string]$f[$llave] }; $mapaD[$k] = $f }
    $comunes = @($d.cols | Where-Object { $_ -ne $llave -and $s.cols -contains $_ })
    $dif = 0; $faltan = 0; $sobran = 0; $detalle = @()
    foreach ($k in $mapaS.Keys) {
        if (-not $mapaD.ContainsKey($k)) { $faltan++; $detalle += "solo en SQL: $k"; continue }
        foreach ($c in $comunes) {
            $a = $mapaS[$k][$c]; $b = $mapaD[$k][$c]
            if ($null -eq $a -and $null -eq $b) { continue }
            if ($null -eq $a -or $null -eq $b) { $dif++; $detalle += "$k.$c SQL=$a DAX=$b"; continue }
            if ($a -is [string]) { if ($a -cne [string]$b) { $dif++; $detalle += "$k.$c SQL='$a' DAX='$b'" }; continue }
            $esc = Escala $a
            $tol = if ($null -ne $esc) { 0.51 * [math]::Pow(10, -$esc) } else { 1e-9 }
            if ([math]::Abs([double]$a - [double]$b) -gt $tol) { $dif++; $detalle += "$k.$c SQL=$a DAX=$b" }
        }
    }
    $sobran = @($mapaD.Keys | Where-Object { -not $mapaS.ContainsKey($_) }).Count
    $estado = if ($dif + $faltan + $sobran -eq 0) { "OK" } else { "FALLA" }
    $fallas += $dif + $faltan + $sobran
    Write-Host ("  {0}: {1} filas, {2} columnas comparadas, diferencias {3}, solo SQL {4}, solo DAX {5} -> {6}" -f $id, $mapaS.Count, $comunes.Count, $dif, $faltan, $sobran, $estado)
    $detalle | Select-Object -First 5 | ForEach-Object { Write-Host "      $_" }
}

# ---- B. Cifras citadas en las respuestas contra el JSON de la corrida citada ----
$J = @{}
foreach ($n in 1..5) { $J[$n] = [System.IO.File]::ReadAllText((Join-Path $raiz "$Corridas\pregunta-$n.json"), $utf8) | ConvertFrom-Json }
function Res($n, $r) { return @($J[$n].resultados[$r].filas) }
function Fila($n, $r, $col, $val) { return (Res $n $r | Where-Object { $_.$col -eq $val } | Select-Object -First 1) }
function M($x) { return ([double]$x / 1e6).ToString("N2", $inv) + " M" }
function P2($x) { return ([double]$x * 100).ToString("N2", $inv) + " %" }
function Suma($n, $r, $col, $filtro) { $t = 0.0; foreach ($f in (Res $n $r)) { if (& $filtro $f) { $t += [double]$f.$col } }; return $t }

Write-Host "`nB. Cifras citadas en las respuestas (7.3-consulta-ia.md) contra el JSON de la corrida citada"
$todo = { param($f) $true }
$s01 = Fila 1 0 sucursal "Sucursal 01"; $s10 = Fila 1 0 sucursal "Sucursal 10"; $s12 = Fila 1 0 sucursal "Sucursal 12"
$eq = Fila 1 1 familia "Equipamiento"; $sv = Fila 1 1 familia "Servicios"
$a29 = Fila 1 2 articulo "Concepto sintetico 0029"
$reg = @{}; foreach ($c in 'metropolitana', 'occidente', 'oriente', 'sur') { $reg[$c] = Suma 2 0 $c $todo }; $regT = ($reg.Values | Measure-Object -Sum).Sum
$c3 = (Res 3 0)[0]
$l1 = Fila 5 0 lote "01_inicial"; $l2 = Fila 5 0 lote "02_incremental"
$p4 = @(Res 4 0)
$afirmaciones = @(
    @("1: gasto de meses completos", "5,287.28 M", (M (Suma 1 0 gasto $todo))),
    @("1: presupuesto de meses completos", "763.21 M", (M (Suma 1 0 presupuesto $todo))),
    @("1: desviacion total", "4,524.08 M", (M (Suma 1 0 desviacion $todo))),
    @("1: Sucursal 01 desviacion", "384.22 M", (M $s01.desviacion)), @("1: Sucursal 01 relativa", "683.12 %", (P2 $s01.desviacion_relativa)), @("1: Sucursal 01 aporte", "8.49 %", (P2 $s01.aporte)),
    @("1: Sucursal 10 desviacion", "369.67 M", (M $s10.desviacion)), @("1: Sucursal 10 relativa", "541.40 %", (P2 $s10.desviacion_relativa)), @("1: Sucursal 10 aporte", "8.17 %", (P2 $s10.aporte)),
    @("1: Sucursal 12 desviacion", "370.09 M", (M $s12.desviacion)), @("1: Sucursal 12 relativa", "521.58 %", (P2 $s12.desviacion_relativa)), @("1: Sucursal 12 aporte", "8.18 %", (P2 $s12.aporte)),
    @("1: Sucursal 01 es la de mayor aporte", "Sucursal 01", (Res 1 0 | Sort-Object { [double]$_.aporte } -Descending | Select-Object -First 1).sucursal),
    @("1: Sucursal 12 es la de menor desviacion relativa", "Sucursal 12", (Res 1 0 | Sort-Object { [double]$_.desviacion_relativa } | Select-Object -First 1).sucursal),
    @("1: Equipamiento", "540.87 M / 11.96 %", ((M $eq.desviacion) + " / " + (P2 $eq.aporte))),
    @("1: Servicios", "363.35 M / 8.03 %", ((M $sv.desviacion) + " / " + (P2 $sv.aporte))),
    @("1: articulo 0029", "78.68 M / 1,472.32 %", ((M $a29.desviacion) + " / " + (P2 $a29.desviacion_relativa))),
    @("1: articulos 0072 y 0034", "77.22 M / 75.84 M", ((M (Fila 1 2 articulo "Concepto sintetico 0072").desviacion) + " / " + (M (Fila 1 2 articulo "Concepto sintetico 0034").desviacion))),
    @("2: gasto por dia enero 2024", "4.70 M", (M (Fila 2 0 anio_mes "2024-01").gasto_por_dia)),
    @("2: gasto por dia octubre 2024/2025/2026", "5.40 M / 5.66 M / 5.95 M", (((Fila 2 0 anio_mes "2024-10").gasto_por_dia, (Fila 2 0 anio_mes "2025-10").gasto_por_dia, (Fila 2 0 anio_mes "2026-10").gasto_por_dia | ForEach-Object { M $_ }) -join " / ")),
    @("2: 2024", "1,783.83 M", (M (Suma 2 0 total { param($f) $f.anio_mes -like "2024-*" }))),
    @("2: 2025", "1,881.86 M", (M (Suma 2 0 total { param($f) $f.anio_mes -like "2025-*" }))),
    @("2: 2026 enero a octubre", "1,621.59 M", (M (Suma 2 0 total { param($f) $f.anio_mes -like "2026-*" -and $f.tipo_mes -eq "Completo" }))),
    @("2: reparto por region", "24.98 % / 24.96 % / 25.01 % / 25.04 %", (('metropolitana', 'occidente', 'oriente', 'sur' | ForEach-Object { P2 ($reg[$_] / $regT) }) -join " / ")),
    @("2: noviembre 2026 total y por dia", "125.91 M / 25.18 M", ((M (Fila 2 0 anio_mes "2026-11").total) + " / " + (M (Fila 2 0 anio_mes "2026-11").gasto_por_dia))),
    @("3: proveedores y rango", "2000 / 2.34 M / 3.12 M", ("{0} / {1} / {2}" -f $c3.proveedores, (M $c3.gasto_minimo), (M $c3.gasto_maximo))),
    @("3: concentracion", "0.57 % / 5.46 % / 21.23 % / 1575", ("{0} / {1} / {2} / {3}" -f (P2 $c3.participacion_top_10), (P2 $c3.participacion_top_100), (P2 $c3.participacion_20_por_ciento), $c3.proveedores_para_80_por_ciento)),
    @("3: segmentos", "49.45 % (990) / 36.20 % (724) / 14.35 % (286)", ((Res 3 1 | ForEach-Object { "{0} ({1})" -f (P2 $_.participacion), $_.proveedores }) -join " / ")),
    @("3: mayor proveedor", "Proveedor Sintetico 1646 / 3.12 M / 0.058 %", ("{0} / {1} / {2} %" -f (Res 3 2)[0].proveedor, (M (Res 3 2)[0].gasto), ([double](Res 3 2)[0].participacion * 100).ToString("N3", $inv)))
)
foreach ($k in 0..4) {
    $f = $p4[$k]
    # Las veces y los puntos se leen de la razon (por_que), que el SQL arma con la tendencia sin redondear; recalcularlos
    # desde tendencia_pp, ya redondeada a un decimal, puede dar un punto de mas (507.45 -> 507.5 -> 508).
    $mv = [regex]::Match($f.por_que, 'gasta ([\d.]+) veces'); $mp = [regex]::Match($f.por_que, '(?:empeora|mejora) (\d+) pp')
    $afirmaciones += , @("4: prioridad $($k + 1)", $null, ("{0} / {1} / {2} veces / {3} pp" -f ($f.articulo -replace 'Concepto sintetico ', ''), (M $f.desviacion), $mv.Groups[1].Value, $mp.Groups[1].Value))
}
$citas4 = @("0056 / 75.13 M / 13.1 veces / 424 pp", "0072 / 77.22 M / 12.5 veces / 438 pp", "0029 / 78.68 M / 15.7 veces / 541 pp", "0034 / 75.84 M / 14.8 veces / 507 pp", "0093 / 74.56 M / 11.1 veces / 392 pp")
for ($k = 0; $k -lt 5; $k++) { $afirmaciones[$afirmaciones.Count - 5 + $k][1] = $citas4[$k] }
$afirmaciones += @(
    , @("5: lineas y documentos", "4,900,000 / 1,225,000 / 100,000 / 25,000", ("{0} / {1} / {2} / {3}" -f ([double]$l1.lineas).ToString("N0", $inv), ([double]$l1.documentos).ToString("N0", $inv), ([double]$l2.lineas).ToString("N0", $inv), ([double]$l2.documentos).ToString("N0", $inv)))
    , @("5: tasa de anulacion", "1.99 % / 1.92 %", ((P2 $l1.tasa_anulacion) + " / " + (P2 $l2.tasa_anulacion)))
    , @("5: gasto por dia", "5.33 M / 25.18 M", ((M $l1.gasto_por_dia_2026) + " / " + (M $l2.gasto_por_dia_2026)))
    , @("5: documentos por dia", "1,160 / 4,904", (([double]$l1.documentos_por_dia_2026).ToString("N0", $inv) + " / " + ([double]$l2.documentos_por_dia_2026).ToString("N0", $inv)))
    , @("5: ticket promedio", "4,598.35 / 5,134.92", (([double]$l1.ticket_promedio_2026).ToString("N2", $inv) + " / " + ([double]$l2.ticket_promedio_2026).ToString("N2", $inv)))
    , @("5: veces el presupuesto", "4.64 / 25.44", (([double]$l1.veces_el_presupuesto_2026).ToString("N2", $inv) + " / " + ([double]$l2.veces_el_presupuesto_2026).ToString("N2", $inv)))
    , @("5: documentos por dia, veces (calculado)", "4.2", (([double]$l2.documentos_por_dia_2026 / [double]$l1.documentos_por_dia_2026).ToString("N1", $inv)))
    , @("5: ticket, cambio (calculado)", "11.7 %", ((([double]$l2.ticket_promedio_2026 / [double]$l1.ticket_promedio_2026 - 1) * 100).ToString("N1", $inv) + " %"))
    , @("5: mayor cambio de participacion", "Sucursal 08 / 0.33", ("{0} / {1}" -f (Res 5 1)[0].sucursal, ([double](Res 5 1)[0].cambio_puntos).ToString("N2", $inv)))
)
$okB = 0
foreach ($a in $afirmaciones) {
    if ($a[1] -ceq $a[2]) { $okB++ } else { $fallas++; Write-Host ("  FALLA {0}: la respuesta dice '{1}', la corrida da '{2}'" -f $a[0], $a[1], $a[2]) }
}
Write-Host ("  {0} de {1} afirmaciones coinciden con la corrida citada" -f $okB, $afirmaciones.Count)

# Las corridas citadas siguen dando lo mismo que el SQL de hoy
$difC = 0
foreach ($n in 1..5) {
    $k = 0
    foreach ($res in $J[$n].resultados) {
        $s = $sqlSets["$n" + [char](97 + $k)]
        $filasJ = @($res.filas)
        if ($filasJ.Count -ne $s.filas.Count) { $difC++ }
        else {
            for ($i = 0; $i -lt $filasJ.Count; $i++) {
                foreach ($c in $s.cols) {
                    $a = $s.filas[$i][$c]; $b = $filasJ[$i].$c
                    if ($null -eq $a -and $null -eq $b) { continue }
                    if ($a -is [string] -or $b -is [string]) { if ([string]$a -cne [string]$b) { $difC++ } }
                    elseif ([math]::Abs([double]$a - [double]$b) -gt 1e-6) { $difC++ }
                }
            }
        }
        $k++
    }
}
$fallas += $difC
Write-Host ("  Corridas citadas contra el SQL de hoy: {0} diferencias" -f $difC)

if ($fallas) { Write-Host "`nDIFERENCIAS: $fallas" -ForegroundColor Red; exit 1 } else { Write-Host "`nSin diferencias." -ForegroundColor Green }
