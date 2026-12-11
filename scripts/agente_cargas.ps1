<#
Tarea 8.2 - Herramienta del agente de seguimiento de cargas (diseno: docs/arquitectura/agente-seguimiento.md).
Lee las tablas de control (silver.etl_lote, silver.etl_ejecucion, silver.dq_rechazos) y los conteos de gold en el endpoint
SQL de lh_gastos, aplica las 7 reglas de alerta y devuelve JSON con el estado general, las alertas, los lotes, las
ejecuciones, los rechazos y la integridad. Solo lee. Sale con codigo 1 si hay alguna alerta critica.

Requisitos: Azure CLI con `az login` y Windows PowerShell 5.1 (usa System.Data.SqlClient).
Uso (desde la raiz del repo):
  powershell -NoProfile -File .\scripts\agente_cargas.ps1                 # lotes de los ultimos 7 dias
  powershell -NoProfile -File .\scripts\agente_cargas.ps1 -Todos          # todos los lotes
  powershell -NoProfile -File .\scripts\agente_cargas.ps1 -LoteId <uuid>  # un lote
  powershell -NoProfile -File .\scripts\agente_cargas.ps1 -Guardar a.json # ademas guarda la foto de los datos leidos
  powershell -NoProfile -File .\scripts\agente_cargas.ps1 -Datos a.json   # evalua una foto guardada (pruebas sin Fabric)
#>
param(
    [int]$Dias = 7,
    [switch]$Todos,
    [string]$LoteId = "",
    [string]$Guardar = "",
    [string]$Datos = "",
    [int]$MinutosColgada = 30,
    [string]$Servidor = "en5zcnxv6hme7e6qx6gjpovnmy-3i62wl3kcmaupexrzgbvlk5tky.datawarehouse.fabric.microsoft.com",
    [string]$Base = "lh_gastos"
)
$ErrorActionPreference = "Stop"
$raiz = Join-Path $PSScriptRoot ".."
$utf8 = New-Object System.Text.UTF8Encoding $false
$inv = [System.Globalization.CultureInfo]::InvariantCulture

function Leer-Conjuntos($cn, $sql) {
    $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = 300; $cmd.CommandText = $sql
    $rd = $cmd.ExecuteReader(); $sets = New-Object System.Collections.ArrayList
    do {
        $filas = New-Object System.Collections.ArrayList
        while ($rd.Read()) {
            $h = [ordered]@{}
            for ($j = 0; $j -lt $rd.FieldCount; $j++) {
                $v = if ($rd.IsDBNull($j)) { $null } else { $rd.GetValue($j) }
                if ($v -is [decimal]) { $v = [double]$v } elseif ($v -is [datetime]) { $v = $v.ToString("yyyy-MM-dd HH:mm:ss") }
                $h[$rd.GetName($j)] = $v
            }
            [void]$filas.Add([pscustomobject]$h)
        }
        [void]$sets.Add($filas)
    } while ($rd.NextResult())
    $rd.Close()
    return , $sets
}

# ---- 1. Foto de los datos (de Fabric o de un archivo) ----
if ($Datos) {
    $foto = [System.IO.File]::ReadAllText((Resolve-Path $Datos), $utf8) | ConvertFrom-Json
} else {
    $token = (az account get-access-token --resource https://database.windows.net/ --query accessToken -o tsv)
    if (-not $token) { throw "No se obtuvo token: ejecuta az login." }
    $cn = New-Object System.Data.SqlClient.SqlConnection("Server=tcp:$Servidor,1433;Database=$Base;Encrypt=True;Connection Timeout=60")
    $cn.AccessToken = $token; $cn.Open()
    try {
        $sql = @"
SELECT LoteId, Archivo, TipoLote, FilasLeidas, FilasCargadas, FilasRechazadas, WatermarkFechaActualizacion, Estado, FechaInicio, FechaFin
FROM silver.etl_lote ORDER BY FechaInicio;
SELECT EjecucionId, LoteId, Proceso, Estado, FechaInicio, FechaFin, DuracionSegundos, FilasProcesadas, LEFT(MensajeError, 500) AS MensajeError
FROM silver.etl_ejecucion ORDER BY FechaInicio;
WITH r AS (SELECT LoteId, TablaOrigen, ReglaIncumplida, LlaveNatural, Motivo,
                  ROW_NUMBER() OVER (PARTITION BY LoteId, ReglaIncumplida ORDER BY FechaCreacion) AS n FROM silver.dq_rechazos)
SELECT LoteId, TablaOrigen, ReglaIncumplida, COUNT(*) AS Registros,
       STRING_AGG(CASE WHEN n <= 3 THEN CONCAT(LlaveNatural, ': ', Motivo) END, ' | ') AS Ejemplos
FROM r GROUP BY LoteId, TablaOrigen, ReglaIncumplida;
SELECT (SELECT COUNT_BIG(*) FROM gold.fact_gastos) AS FilasGastos,
       (SELECT COUNT_BIG(DISTINCT LineaId) FROM gold.fact_gastos) AS LineasDistintas,
       (SELECT SUM(CAST(LineaId AS BIGINT)) FROM gold.fact_gastos) AS HuellaLineaId,
       (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto) AS FilasPresupuesto,
       SYSUTCDATETIME() AS LeidoUtc;
"@
        $s = Leer-Conjuntos $cn $sql
        $foto = [pscustomobject]@{ lotes = $s[0]; ejecuciones = $s[1]; rechazos = $s[2]; gold = $s[3][0] }
    } finally { $cn.Close() }
    if ($Guardar) { [System.IO.File]::WriteAllText((Join-Path (Get-Location) $Guardar), ($foto | ConvertTo-Json -Depth 6), $utf8) }
}
$manifiesto = [System.IO.File]::ReadAllText((Join-Path $raiz "01_Claude_Gastos\01_Claude_Gastos\MANIFIESTO.json"), $utf8) | ConvertFrom-Json
$esperado = @{}; foreach ($a in $manifiesto.archivos) { $esperado[$a.ruta] = [int64]$a.filas_datos }

# ---- 2. Ventana de revision ----
$ahora = [datetime]::ParseExact($foto.gold.LeidoUtc.Substring(0, 19), "yyyy-MM-dd HH:mm:ss", $inv)
$todosLotes = @($foto.lotes)
$lotes = if ($LoteId) { @($todosLotes | Where-Object { $_.LoteId -eq $LoteId }) }
         elseif ($Todos) { $todosLotes }
         else { @($todosLotes | Where-Object { [datetime]::ParseExact($_.FechaInicio, "yyyy-MM-dd HH:mm:ss", $inv) -ge $ahora.AddDays(-$Dias) }) }
$idsVentana = @($lotes | ForEach-Object { $_.LoteId })
$ejecs = @($foto.ejecuciones | Where-Object { $idsVentana -contains $_.LoteId })
$rech = @($foto.rechazos | Where-Object { $idsVentana -contains $_.LoteId })
$archivoDe = @{}; foreach ($l in $todosLotes) { $archivoDe[$l.LoteId] = $l.Archivo }

# ---- 3. Reglas ----
$alertas = New-Object System.Collections.ArrayList
function Alerta($regla, $nivel, $objeto, $detalle, $accion) { [void]$alertas.Add([ordered]@{ regla = $regla; nivel = $nivel; objeto = $objeto; detalle = $detalle; accion_sugerida = $accion }) }
function Minutos($ini) { return [math]::Round(($ahora - [datetime]::ParseExact($ini, "yyyy-MM-dd HH:mm:ss", $inv)).TotalMinutes, 1) }

# R1 Carga fallida
foreach ($l in ($lotes | Where-Object { $_.Estado -eq "Fallido" })) {
    Alerta "R1" "Critica" $l.Archivo ("El lote {0} ({1}) quedo Fallido; inicio {2}." -f $l.LoteId, $l.TipoLote, $l.FechaInicio) "Revisar el mensaje de error de su ejecucion, corregir la causa y volver a cargar el archivo; el lote fallido no dejo filas nuevas en gold si la integridad (R2) esta OK."
}
foreach ($e in ($ejecs | Where-Object { $_.Estado -eq "Fallido" })) {
    Alerta "R1" "Critica" ("{0} de {1}" -f $e.Proceso, $archivoDe[$e.LoteId]) ("La ejecucion fallo a los {0} s. Error: {1}" -f $e.DuracionSegundos, $e.MensajeError) "Corregir la causa del error y repetir la carga; la carga es idempotente (SHA-256 y MERGE por llave natural)."
}
# R2 Integridad de gold (siempre sobre todos los lotes, no solo la ventana)
$g = $foto.gold
$cargDetalle = 0; foreach ($l in ($todosLotes | Where-Object { $_.Estado -eq "Exitoso" -and $_.Archivo -like "*detalle_documentos.csv" -and $_.TipoLote -in @("Inicial", "Incremental") })) { $cargDetalle += [int64]$l.FilasCargadas }
$cargPpto = 0; foreach ($l in ($todosLotes | Where-Object { $_.Estado -eq "Exitoso" -and $_.Archivo -like "*presupuestos.csv" -and $_.TipoLote -in @("Inicial", "Incremental") })) { $cargPpto += [int64]$l.FilasCargadas }
if ([int64]$g.FilasGastos -ne $cargDetalle) { Alerta "R2" "Critica" "gold.fact_gastos" ("Tiene {0:N0} filas y los lotes exitosos de 01_inicial y 02_incremental cargaron {1:N0}: hay {2:N0} filas de mas o de menos (por ejemplo, registros de una prueba que entraron a los datos validos)." -f [int64]$g.FilasGastos, $cargDetalle, ([int64]$g.FilasGastos - $cargDetalle)) "Identificar el lote que agrego o quito filas (etl_lote y dq_rechazos) y restaurar fact_gastos desde el historial de Delta o recargar el lote." }
if ([int64]$g.FilasGastos -ne [int64]$g.LineasDistintas) { Alerta "R2" "Critica" "gold.fact_gastos" ("Tiene {0:N0} filas pero {1:N0} LineaId distintos: hay lineas duplicadas." -f [int64]$g.FilasGastos, [int64]$g.LineasDistintas) "Eliminar los duplicados por LineaId y revisar la llave del MERGE." }
if ([int64]$g.FilasPresupuesto -ne $cargPpto) { Alerta "R2" "Critica" "gold.fact_gastos_presupuesto" ("Tiene {0:N0} filas y los lotes exitosos de presupuesto cargaron {1:N0}." -f [int64]$g.FilasPresupuesto, $cargPpto) "Revisar el ultimo lote de presupuesto." }
# R3 Carga colgada
foreach ($l in ($lotes | Where-Object { $_.Estado -eq "EnCurso" })) { $m = Minutos $l.FechaInicio; if ($m -gt $MinutosColgada) { Alerta "R3" "Critica" $l.Archivo ("El lote sigue EnCurso desde hace {0} minutos." -f $m) "Revisar el notebook de carga en Fabric (ejecucion detenida o en error) y cerrar el lote." } }
foreach ($e in ($ejecs | Where-Object { $_.Estado -eq "EnCurso" })) { $m = Minutos $e.FechaInicio; if ($m -gt $MinutosColgada) { Alerta "R3" "Critica" ("{0} de {1}" -f $e.Proceso, $archivoDe[$e.LoteId]) ("La ejecucion sigue EnCurso desde hace {0} minutos." -f $m) "Revisar la sesion de Spark del notebook." } }
# R4 Filas que no cuadran
foreach ($l in ($lotes | Where-Object { $_.Estado -eq "Exitoso" })) {
    $suma = [int64]$l.FilasCargadas + [int64]$l.FilasRechazadas
    if ([int64]$l.FilasLeidas -ne $suma) { Alerta "R4" "Advertencia" $l.Archivo ("Leyo {0:N0} filas pero cargo {1:N0} y rechazo {2:N0} (suman {3:N0})." -f [int64]$l.FilasLeidas, [int64]$l.FilasCargadas, [int64]$l.FilasRechazadas, $suma) "Revisar si hay filas descartadas sin registro en dq_rechazos." }
}
# R5 Distinto del manifiesto
foreach ($l in ($lotes | Where-Object { $_.Estado -eq "Exitoso" -and $_.TipoLote -in @("Inicial", "Incremental") })) {
    if ($esperado.ContainsKey($l.Archivo) -and [int64]$l.FilasLeidas -ne $esperado[$l.Archivo]) { Alerta "R5" "Advertencia" $l.Archivo ("Leyo {0:N0} filas y el manifiesto dice {1:N0}." -f [int64]$l.FilasLeidas, $esperado[$l.Archivo]) "Verificar el archivo contra MANIFIESTO.json (conteo y SHA-256) antes de usar sus datos." }
}
# R6 Registros en cuarentena
foreach ($r in $rech) {
    $l = $todosLotes | Where-Object { $_.LoteId -eq $r.LoteId } | Select-Object -First 1
    $esPrueba = $l.TipoLote -eq "Prueba"
    $det = "{0:N0} registro(s) de {1} en cuarentena por la regla {2}. Ejemplos: {3}" -f [int64]$r.Registros, $r.TablaOrigen, $r.ReglaIncumplida, $r.Ejemplos
    if ($esPrueba) { $det = "Prueba fallida (esperada): " + $det }
    Alerta "R6" "Advertencia" $l.Archivo $det ($(if ($esPrueba) { "Es una prueba controlada: confirmar que los registros quedaron en dq_rechazos y que la integridad de gold (R2) no cambio." } else { "Revisar los registros en silver.dq_rechazos, corregir el origen y volver a cargarlos." }))
}
# R7 Carga lenta: ejecuciones de 30 s o mas con menos de un tercio de la velocidad mediana de su proceso (todo el historial)
$velocidades = @{}
foreach ($e in ($foto.ejecuciones | Where-Object { $_.Estado -eq "Exitoso" -and [double]$_.DuracionSegundos -gt 0 })) {
    if (-not $velocidades.ContainsKey($e.Proceso)) { $velocidades[$e.Proceso] = New-Object System.Collections.ArrayList }
    [void]$velocidades[$e.Proceso].Add([double]$e.FilasProcesadas / [double]$e.DuracionSegundos)
}
function Mediana($xs) { $o = @($xs | Sort-Object); $n = $o.Count; if ($n % 2) { return $o[[int][math]::Floor($n / 2)] } return ($o[$n / 2 - 1] + $o[$n / 2]) / 2 }
foreach ($e in ($ejecs | Where-Object { $_.Estado -eq "Exitoso" -and [double]$_.DuracionSegundos -ge 30 })) {
    $med = Mediana $velocidades[$e.Proceso]; $vel = [double]$e.FilasProcesadas / [double]$e.DuracionSegundos
    if ($vel -lt $med / 3) { Alerta "R7" "Informacion" ("{0} de {1}" -f $e.Proceso, $archivoDe[$e.LoteId]) ("Proceso {0:N0} filas en {1:N1} s ({2:N0} filas/s); la mediana de {3} es {4:N0} filas/s." -f [double]$e.FilasProcesadas, [double]$e.DuracionSegundos, $vel, $e.Proceso, $med) "Revisar el tamano de los archivos de la tabla destino (OPTIMIZE) o el plan del MERGE si la lentitud se repite." }
}

# ---- 4. Salida ----
$orden = @{ Critica = 0; Advertencia = 1; Informacion = 2 }
$alertasOrd = @($alertas | Sort-Object { $orden[$_.nivel] }, { $_.regla })
$nC = @($alertas | Where-Object { $_.nivel -eq "Critica" }).Count
$nA = @($alertas | Where-Object { $_.nivel -eq "Advertencia" }).Count
$nI = @($alertas | Where-Object { $_.nivel -eq "Informacion" }).Count
$estado = if ($nC + $nA -gt 0) { "ALERTA" } elseif ($nI -gt 0) { "OK con observaciones" } else { "OK" }
$cargas = foreach ($l in $lotes) {
    $dur = if ($l.FechaFin) { [math]::Round(([datetime]::ParseExact($l.FechaFin, "yyyy-MM-dd HH:mm:ss", $inv) - [datetime]::ParseExact($l.FechaInicio, "yyyy-MM-dd HH:mm:ss", $inv)).TotalSeconds, 0) } else { $null }
    [ordered]@{ archivo = $l.Archivo; tipo = $l.TipoLote; estado = $l.Estado; inicio_utc = $l.FechaInicio; duracion_s = $dur; filas_leidas = $l.FilasLeidas; filas_cargadas = $l.FilasCargadas; filas_rechazadas = $l.FilasRechazadas; lote_id = $l.LoteId }
}
$salida = [ordered]@{
    estado_general = $estado
    alertas_por_nivel = [ordered]@{ critica = $nC; advertencia = $nA; informacion = $nI }
    alertas = $alertasOrd
    cargas = @($cargas)
    ejecuciones = @($ejecs | ForEach-Object { [ordered]@{ proceso = $_.Proceso; archivo = $archivoDe[$_.LoteId]; estado = $_.Estado; inicio_utc = $_.FechaInicio; duracion_s = $_.DuracionSegundos; filas = $_.FilasProcesadas; error = $_.MensajeError } })
    rechazos = @($rech | ForEach-Object { [ordered]@{ archivo = $archivoDe[$_.LoteId]; tabla = $_.TablaOrigen; regla = $_.ReglaIncumplida; registros = $_.Registros; ejemplos = $_.Ejemplos } })
    integridad = [ordered]@{ filas_fact_gastos = $g.FilasGastos; lineas_distintas = $g.LineasDistintas; huella_lineaid = $g.HuellaLineaId; filas_esperadas_por_lotes = $cargDetalle; filas_fact_presupuesto = $g.FilasPresupuesto; filas_presupuesto_esperadas = $cargPpto; lineas_totales_manifiesto = $manifiesto.lineas_totales }
    revision = [ordered]@{ ventana = $(if ($LoteId) { "lote $LoteId" } elseif ($Todos) { "todos los lotes" } else { "ultimos $Dias dias" }); lotes_revisados = $lotes.Count; leido_utc = $foto.gold.LeidoUtc.Substring(0, 19); fuente = $(if ($Datos) { "foto guardada: $Datos" } else { "endpoint SQL de lh_gastos (silver.etl_lote, silver.etl_ejecucion, silver.dq_rechazos, gold)" }) }
}
[Console]::OutputEncoding = $utf8
$salida | ConvertTo-Json -Depth 6
if ($nC -gt 0) { exit 1 }
