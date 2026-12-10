$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not (Test-Path 'runtime\edge-classic.exe') -or -not (Test-Path 'runtime\edge_defs.epk') -or -not (Test-Path 'data\freedoom2.wad')) { throw 'Execute PREPARAR.ps1 primeiro.' }
$dist = Join-Path $PSScriptRoot 'dist\EstouLouco'
if (Test-Path -LiteralPath $dist) { Remove-Item -LiteralPath $dist -Recurse -Force }
New-Item -ItemType Directory -Force -Path $dist | Out-Null
Copy-Item -LiteralPath 'runtime','data','game','GERAR_CONTEUDO.ps1','JOGAR.bat','branding.cfg','README.md','LICENSE','UPSTREAM.txt' -Destination $dist -Recurse
# Archive the exact modified engine tree used for the binary.
$actual = git rev-parse 'HEAD:estou louco/engine'
if ($LASTEXITCODE -ne 0 -or -not (Test-Path 'runtime\mouse-menu-build.txt') -or $actual -ne (Get-Content 'runtime\mouse-menu-build.txt' -Raw).Trim()) { throw 'A fonte precisa corresponder ao binario compilado.' }
$archive = Join-Path $dist 'EDGE-Classic-source.zip'
& git archive --format=zip "--output=$archive" 'HEAD:estou louco/engine'
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $archive)) { throw 'Falha arquivando o codigo-fonte.' }
# Include the project launcher and build scripts as editable source.
$project = Join-Path $dist 'project-source'
New-Item -ItemType Directory -Force -Path $project | Out-Null
Copy-Item -LiteralPath 'PREPARAR.ps1','BAIXAR_DADOS.ps1','OBTER_FONTE.ps1','COMPILAR.ps1','COMPILAR.bat','EMPACOTAR.ps1','GERAR_CONTEUDO.ps1','TESTAR.ps1','JOGAR.bat','branding.cfg','README.md','LICENSE','UPSTREAM.txt' -Destination $project
Copy-Item -LiteralPath 'game' -Destination $project -Recurse
Write-Host "Pacote criado em $dist"
