<#
.SYNOPSIS
  Publica el modelo semantico local (powerbi/Control de Gastos.SemanticModel) en el workspace de Fabric
  con updateDefinition y espera a que termine. Sirve para llevar medidas nuevas al modelo publicado.
.NOTES
  Requiere `az login` con la cuenta de Solcomp. Cada llamada a Fabric lleva la cabecera x-ms-fabric-skill.
#>
param(
  [string]$Carpeta = (Join-Path $PSScriptRoot '..\powerbi\Control de Gastos.SemanticModel'),
  [string]$WorkspaceId = '2fab3dda-136a-4701-92f1-c98355abb356',
  [string]$ModeloId = '857014fa-c69c-4935-8915-9b1738d7fd4b'
)
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path $Carpeta).Path
$token = az account get-access-token --resource https://api.fabric.microsoft.com --query accessToken -o tsv
$h = @{ Authorization = "Bearer $token"; 'x-ms-fabric-skill' = 'semantic-model-authoring' }
$partes = foreach ($f in Get-ChildItem -Path $raiz -Recurse -File) {
  $rel = $f.FullName.Substring($raiz.Length + 1).Replace('\', '/')
  if ($rel -eq '.platform' -or $rel -like '.pbi/*') { continue }
  @{ path = $rel; payload = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f.FullName)); payloadType = 'InlineBase64' }
}
$cuerpo = @{ definition = @{ parts = @($partes) } } | ConvertTo-Json -Depth 8 -Compress
Write-Host ("Partes: {0}" -f @($partes).Count)
$uri = "https://api.fabric.microsoft.com/v1/workspaces/$WorkspaceId/semanticModels/$ModeloId/updateDefinition"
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
Write-Host 'Modelo publicado.'
