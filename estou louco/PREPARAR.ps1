$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtime = Join-Path $PSScriptRoot 'runtime'
$exe = Join-Path $runtime 'edge-classic.exe'
$epk = Join-Path $runtime 'edge_defs.epk'
if (-not ((Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $epk) -and (Test-Path 'runtime\mouse-menu-build.txt'))) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\COMPILAR.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'Falha compilando o motor com menu de mouse.' }
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'branding.cfg') -Destination $runtime -Force
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\BAIXAR_DADOS.ps1"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path 'data\freedoom2.wad')) { throw 'Falha na preparacao do IWAD.' }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\GERAR_CONTEUDO.ps1"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path 'game\estou-louco.wad')) { throw 'Falha ao gerar conteudo Lua.' }
Write-Host 'Estou Louco preparado.'
