$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtime = Join-Path $PSScriptRoot 'runtime'
$exe = Join-Path $runtime 'edge-classic.exe'
$wad = Join-Path $PSScriptRoot 'data\freedoom2.wad'
if (-not (Test-Path -LiteralPath $exe) -or -not (Test-Path -LiteralPath $wad)) { throw 'Execute PREPARAR.ps1 primeiro.' }
$logs = Join-Path $PSScriptRoot 'test-results'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$log = Join-Path $runtime 'estou-louco.log'
$debug = Join-Path $runtime 'debug.txt'
foreach ($path in @($log,$debug)) { if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force } }
$env:SDL_AUDIODRIVER = 'dummy'
$arguments = '-portable -windowed -iwad "' + $wad + '" -warp 1 -nomonsters'
$p = Start-Process -FilePath $exe -WorkingDirectory $runtime -ArgumentList $arguments -PassThru
$ok = $false
try {
    $deadline = [DateTime]::UtcNow.AddSeconds(35)
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        $p.Refresh()
        if ($p.HasExited) { throw "Motor encerrou antes de iniciar: $($p.ExitCode)" }
        if ((Test-Path -LiteralPath $log) -and (Select-String -LiteralPath $log -Pattern 'initialisation complete' -Quiet -ErrorAction SilentlyContinue)) {
            Start-Sleep -Seconds 3
            $p.Refresh()
            if ($p.HasExited) { throw 'Motor encerrou apos inicializar.' }
            $ok = $true
            break
        }
    }
    if (-not $ok) { throw 'Motor nao confirmou inicializacao em 35 segundos. Verifique logs e suporte grafico do runner.' }
    Write-Host 'STARTUP_OK: motor inicializado com IWAD Freedoom, processo permaneceu ativo.'
} finally {
    if (-not $p.HasExited) {
        [void]$p.CloseMainWindow()
        if (-not $p.WaitForExit(3000)) { $p.Kill(); $p.WaitForExit() }
    }
    foreach ($path in @($log,$debug)) {
        if (Test-Path -LiteralPath $path) { Copy-Item -LiteralPath $path -Destination $logs -Force; Get-Content -LiteralPath $path -Tail 60 }
    }
}
