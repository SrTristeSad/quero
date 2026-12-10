$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtime = Join-Path $PSScriptRoot 'runtime'
$exe = Join-Path $runtime 'edge-classic.exe'
$epk = Join-Path $runtime 'edge_defs.epk'
if (-not ((Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $epk))) {
    $downloads = Join-Path $PSScriptRoot '.downloads'
    New-Item -ItemType Directory -Force -Path $downloads | Out-Null
    $zip = Join-Path $downloads 'edge-classic-1.53-win64.zip'
    $sha = '255a060f118efba22cf2af7ff8dec918fa44adc9c9fb63dce116c9176dc2d3c2'
    if (-not (Test-Path -LiteralPath $zip) -or (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $sha) {
        Write-Host 'Baixando EDGE-Classic 1.53 oficial (Windows 64 bits)...'
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/edge-classic/EDGE-classic/releases/download/1.53/edge-classic-win64.zip' -OutFile "$zip.partial"
        if ((Get-FileHash -LiteralPath "$zip.partial" -Algorithm SHA256).Hash -ne $sha) { throw 'SHA256 do EDGE-Classic incorreto.' }
        Move-Item -LiteralPath "$zip.partial" -Destination $zip -Force
    }
    $tmp = Join-Path $downloads ([guid]::NewGuid().ToString())
    try {
        Expand-Archive -LiteralPath $zip -DestinationPath $tmp
        $found = Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter 'edge-classic.exe' | Select-Object -First 1
        if (-not $found) { throw 'Executavel EDGE ausente no ZIP.' }
        if (-not (Test-Path (Join-Path $found.Directory.FullName 'edge_defs.epk'))) { throw 'edge_defs.epk ausente no ZIP.' }
        New-Item -ItemType Directory -Force -Path $runtime | Out-Null
        Get-ChildItem -LiteralPath $found.Directory.FullName -Force | Copy-Item -Destination $runtime -Recurse -Force
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    }
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'branding.cfg') -Destination $runtime -Force
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\BAIXAR_DADOS.ps1"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path 'data\freedoom2.wad')) { throw 'Falha na preparacao do IWAD.' }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\GERAR_CONTEUDO.ps1"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path 'game\estou-louco.wad')) { throw 'Falha ao gerar conteudo Lua.' }
Write-Host 'Estou Louco preparado.'
