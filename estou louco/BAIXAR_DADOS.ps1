$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$dest = Join-Path $PSScriptRoot 'data'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
if (Test-Path (Join-Path $dest 'freedoom2.wad')) { Write-Host 'IWAD ja presente.'; exit 0 }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('estou-louco-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $url = 'https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0.zip'
    $zip = Join-Path $tmp 'freedoom.zip'
    Write-Host 'Baixando Freedoom 0.13.0 (recursos livres)...'
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
    $checksumFile = Join-Path $tmp 'CHECKSUM'
    Invoke-WebRequest -Uri 'https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0-CHECKSUM' -OutFile $checksumFile -UseBasicParsing
    $lines = Get-Content -LiteralPath $checksumFile
    $verified = $false
    foreach ($line in $lines) {
        if ($line -match '([0-9A-Fa-f]{64})\s+\*?freedoom-0\.13\.0\.zip\s*$' -or $line -match 'SHA256\s*\(freedoom-0\.13\.0\.zip\)\s*=\s*([0-9A-Fa-f]{64})') {
            if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $Matches[1]) { throw 'Checksum SHA256 incorreto.' }
            $verified = $true
            break
        }
    }
    if (-not $verified) { Write-Warning 'Checksum SHA256 nao encontrado no formato esperado; confira a assinatura oficial antes de redistribuir.' }
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tmp 'unzip')
    $wad = Get-ChildItem -LiteralPath (Join-Path $tmp 'unzip') -Recurse -File -Filter 'freedoom2.wad' | Select-Object -First 1
    if (-not $wad) { throw 'freedoom2.wad ausente no pacote.' }
    Get-ChildItem -LiteralPath $wad.Directory.FullName -File | Where-Object { $_.Extension -ne '.wad' } | Copy-Item -Destination $dest -Force
    Copy-Item -LiteralPath $wad.FullName -Destination (Join-Path $dest 'freedoom2.wad')
    Write-Host 'Dados instalados em data\freedoom2.wad (Freedoom Phase 2).'
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
