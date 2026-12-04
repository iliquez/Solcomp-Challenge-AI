<#
Tarea 3.5 - Ejecuta los controles de calidad de fabric/sql/calidad/ contra el endpoint SQL del Lakehouse lh_gastos y
muestra cada resultado con su duracion. Solo lee: no modifica ninguna tabla.

Requisitos: Azure CLI con `az login` hecho en el tenant del reto y Windows PowerShell 5.1 (usa System.Data.SqlClient;
no hace falta sqlcmd ni pyodbc). El token se pide al vuelo con `az account get-access-token` y no se guarda.

Uso (desde la raiz del repo, en Windows PowerShell, no en pwsh):
  powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1
  powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1 -Archivo 04_huerfanos_y_unicidad.sql
  powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1 -Carpeta metricas   # tarea 3.6: metricas de referencia
El servidor es el "SQL connection string" del endpoint SQL de lh_gastos (Fabric > lh_gastos > Configuracion).
#>
param(
    [string]$Servidor = "en5zcnxv6hme7e6qx6gjpovnmy-3i62wl3kcmaupexrzgbvlk5tky.datawarehouse.fabric.microsoft.com",
    [string]$Base = "lh_gastos",
    [string]$Carpeta = "calidad",               # subcarpeta de fabric/sql: calidad (3.5) o metricas (3.6)
    [string]$Archivo = "",                      # un solo .sql de esa carpeta; vacio = todos
    [int]$Timeout = 600
)
$ErrorActionPreference = "Stop"
$carpeta = Join-Path $PSScriptRoot "..\fabric\sql\$Carpeta"
$scripts = if ($Archivo) { Get-Item (Join-Path $carpeta $Archivo) } else { Get-ChildItem $carpeta -Filter "*.sql" | Sort-Object Name }

$token = (az account get-access-token --resource https://database.windows.net/ --query accessToken -o tsv)
if (-not $token) { throw "No se obtuvo token: ejecuta az login." }
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=tcp:$Servidor,1433;Database=$Base;Encrypt=True;Connection Timeout=60")
$cn.AccessToken = $token
$cn.Open()
$fallas = 0
try {
    foreach ($s in $scripts) {
        "===== $($s.Name)"
        $cmd = $cn.CreateCommand(); $cmd.CommandTimeout = $Timeout
        $cmd.CommandText = [System.IO.File]::ReadAllText($s.FullName, [System.Text.Encoding]::UTF8)
        $reloj = [Diagnostics.Stopwatch]::StartNew()
        $rd = $cmd.ExecuteReader()
        do {
            (0..($rd.FieldCount - 1) | ForEach-Object { $rd.GetName($_) }) -join " | "
            while ($rd.Read()) {
                $fila = (0..($rd.FieldCount - 1) | ForEach-Object { if ($rd.IsDBNull($_)) { "NULL" } else { [string]$rd.GetValue($_) } })
                $fila -join " | "
                if ($fila[-1] -eq "FALLA") { $fallas++ }
            }
            ""
        } while ($rd.NextResult())
        $rd.Close()
        "-- {0:N1} s" -f $reloj.Elapsed.TotalSeconds
    }
} finally { $cn.Close() }
if ($fallas) { Write-Host "FALLAS: $fallas" -ForegroundColor Red; exit 1 } else { Write-Host "Sin fallas." -ForegroundColor Green }
