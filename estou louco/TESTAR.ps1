$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$exe = Join-Path $PSScriptRoot 'build\bin\estou-louco.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw 'Execute COMPILAR.bat primeiro.' }
if (-not (Test-Path 'data\doom2.wad')) { & powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\BAIXAR_DADOS.ps1"; if ($LASTEXITCODE -ne 0) { throw 'Falha ao obter dados.' } }
$logs = Join-Path $PSScriptRoot 'test-results'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$out = Join-Path $logs 'stdout.txt'
$err = Join-Path $logs 'stderr.txt'
$env:SDL_VIDEODRIVER = 'dummy'
$env:SDL_AUDIODRIVER = 'dummy'
$env:DOOMWADDIR = 'data'
$proc = Start-Process -FilePath $exe -WorkingDirectory $PSScriptRoot -ArgumentList '-warp','1','-smoketest','-nosound','-nomonsters','-lua','scripts/smoke.lua','-config','test-results/smoke.cfg' -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
if (-not $proc.WaitForExit(45000)) { $proc.Kill(); $proc.WaitForExit(); Get-Content $out,$err; throw 'Tempo limite do teste.' }
Get-Content $out,$err
if ($proc.ExitCode -ne 0 -or -not (Select-String -LiteralPath $out -Pattern 'SMOKE_OK:' -Quiet) -or -not (Select-String -LiteralPath $out -Pattern 'LUA_ASSERTIONS_OK' -Quiet)) { throw 'Teste de integracao falhou.' }
Write-Host 'Teste de integracao aprovado.'
