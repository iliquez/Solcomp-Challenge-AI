<#
.SYNOPSIS
  Publica el reporte PBIR local (powerbi/Control de Gastos.Report) en el workspace de Fabric
  con updateDefinition y espera a que termine la operacion.
.NOTES
  Requiere `az login` con la cuenta de Solcomp. No toca el modelo semantico.
  Cada llamada a api.fabric.microsoft.com lleva la cabecera x-ms-fabric-skill.
#>
param(
  [string]$Carpeta = (Join-Path $PSScriptRoot '..\powerbi\Control de Gastos.Report'),
  [string]$WorkspaceId = '2fab3dda-136a-4701-92f1-c98355abb356',
  [string]$ReporteId = '40e3c91a-074e-4d7d-98ec-38d1573a9595'
)
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path $Carpeta).Path
$token = az account get-access-token --resource https://api.fabric.microsoft.com --query accessToken -o tsv
$h = @{ Authorization = "Bearer $token"; 'x-ms-fabric-skill' = 'powerbi-report-cli' }

$partes = foreach ($f in Get-ChildItem -Path $raiz -Recurse -File) {
  $rel = $f.FullName.Substring($raiz.Length + 1).Replace('\', '/')
  if ($rel -eq '.platform' -or $rel -like '.pbi/*') { continue }
  @{ path = $rel; payload = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f.FullName)); payloadType = 'InlineBase64' }
}
$cuerpo = @{ definition = @{ parts = @($partes) } } | ConvertTo-Json -Depth 8 -Compress
Write-Host ("Partes: {0}" -f @($partes).Count)

$uri = "https://api.fabric.microsoft.com/v1/workspaces/$WorkspaceId/reports/$ReporteId/updateDefinition"
$r = Invoke-WebRequest -Uri $uri -Method Post -Headers $h -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($cuerpo)) -UseBasicParsing
if ($r.StatusCode -eq 202) {
  $op = $r.Headers['x-ms-operation-id']; if ($op -is [array]) { $op = $op[0] }
  do {
    Start-Sleep -Seconds 3
    $s = Invoke-RestMethod -Uri "https://api.fabric.microsoft.com/v1/operations/$op" -Headers $h
    Write-Host ("Estado: {0}" -f $s.status)
  } while ($s.status -in 'NotStarted', 'Running')
  if ($s.status -ne 'Succeeded') { throw ("Fallo la publicacion: " + ($s | ConvertTo-Json -Depth 5)) }
}
Write-Host 'Reporte publicado.'
