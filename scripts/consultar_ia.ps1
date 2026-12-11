<#
Tarea 7.3 - Herramienta de la consulta con IA. Ejecuta la consulta agregada de una pregunta de negocio
(fabric/sql/consultas/0N_*.sql, tarea 7.2) contra el endpoint SQL de lh_gastos y devuelve el resultado en JSON, con el
archivo de la consulta, la hora de la corrida y su duracion, para que la IA responda citando de donde sale cada cifra.
Solo lee. Rechaza cualquier resultado de mas de 100 filas: la IA lee resultados agregados, nunca el detalle.

Requisitos: Azure CLI con `az login` en el tenant del reto y Windows PowerShell 5.1 (usa System.Data.SqlClient).
Uso (desde la raiz del repo):
  powershell -NoProfile -File .\scripts\consultar_ia.ps1 -Pregunta 3
Preguntas:
  1 Que sucursales y conceptos explican las desviaciones del presupuesto
  2 Como evoluciona el gasto neto mensual por region
  3 Que proveedores concentran el gasto
  4 Que partidas deben revisarse primero y por que
  5 Que cambio tras la carga incremental
#>
param(
    [Parameter(Mandatory = $true)][ValidateSet(1, 2, 3, 4, 5)][int]$Pregunta,
    [string]$Servidor = "en5zcnxv6hme7e6qx6gjpovnmy-3i62wl3kcmaupexrzgbvlk5tky.datawarehouse.fabric.microsoft.com",
    [string]$Base = "lh_gastos",
    [int]$MaxFilas = 100
)
$ErrorActionPreference = "Stop"
$utf8 = New-Object System.Text.UTF8Encoding $false
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$preguntas = @{
    1 = "¿Qué sucursales y conceptos explican las desviaciones del presupuesto?"
    2 = "¿Cómo evoluciona el gasto neto mensual por región?"
    3 = "¿Qué proveedores concentran el gasto?"
    4 = "¿Qué partidas deben revisarse primero y por qué?"
    5 = "¿Qué cambió tras la carga incremental?"
}
$carpeta = Join-Path $PSScriptRoot "..\fabric\sql\consultas"
$archivo = Get-ChildItem $carpeta -Filter ("{0:D2}_*.sql" -f $Pregunta) | Select-Object -First 1
if (-not $archivo) { throw "No existe la consulta de la pregunta $Pregunta en fabric/sql/consultas." }
$sql = [System.IO.File]::ReadAllText($archivo.FullName, $utf8)

# Nombre de cada resultado: el comentario "-- Na. ..." que lo precede en el archivo
$titulos = @([regex]::Matches($sql, '(?m)^--\s*(\d+[a-z])\.\s*(.+)$') | ForEach-Object { "$($_.Groups[1].Value). $($_.Groups[2].Value.Trim())" })

$token = (az account get-access-token --resource https://database.windows.net/ --query accessToken -o tsv)
if (-not $token) { throw "No se obtuvo token: ejecuta az login." }
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=tcp:$Servidor,1433;Database=$Base;Encrypt=True;Connection Timeout=60")
$cn.AccessToken = $token
$inicio = [DateTime]::UtcNow
$reloj = [Diagnostics.Stopwatch]::StartNew()
$cn.Open()
$resultados = New-Object System.Collections.ArrayList
try {
    $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = 300; $cmd.CommandText = $sql
    $rd = $cmd.ExecuteReader()
    $i = 0
    do {
        $cols = @(0..($rd.FieldCount - 1) | ForEach-Object { $rd.GetName($_) })
        $filas = New-Object System.Collections.ArrayList
        while ($rd.Read()) {
            if ($filas.Count -ge $MaxFilas) { throw "El resultado $($i + 1) supera $MaxFilas filas: la consulta no es agregada." }
            $fila = [ordered]@{}
            for ($j = 0; $j -lt $rd.FieldCount; $j++) {
                $v = if ($rd.IsDBNull($j)) { $null } else { $rd.GetValue($j) }
                if ($v -is [decimal] -or $v -is [double] -or $v -is [single]) { $v = [double]::Parse(([decimal]$v).ToString($inv), $inv) }
                elseif ($v -is [datetime]) { $v = $v.ToString("yyyy-MM-dd HH:mm:ss") }
                $fila[$cols[$j]] = $v
            }
            [void]$filas.Add($fila)
        }
        $nombre = if ($i -lt $titulos.Count) { $titulos[$i] } else { "Resultado $($i + 1)" }
        [void]$resultados.Add([ordered]@{ resultado = $nombre; columnas = $cols; filas = $filas })
        $i++
    } while ($rd.NextResult())
    $rd.Close()
} finally { $cn.Close() }

$salida = [ordered]@{
    pregunta     = $Pregunta
    texto        = $preguntas[$Pregunta]
    consulta     = "fabric/sql/consultas/" + $archivo.Name
    fuente       = "Endpoint SQL de lh_gastos (workspace Control de Gastos)"
    ejecutada_utc = $inicio.ToString("yyyy-MM-dd HH:mm:ss")
    duracion_s   = [math]::Round($reloj.Elapsed.TotalSeconds, 1)
    resultados   = $resultados
}
$json = $salida | ConvertTo-Json -Depth 8
[Console]::OutputEncoding = $utf8
$json
