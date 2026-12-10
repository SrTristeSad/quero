$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$bin = Join-Path $PSScriptRoot 'build\bin'
if (-not (Test-Path (Join-Path $bin 'estou-louco.exe'))) { throw 'Compile antes de empacotar.' }
if (-not (Test-Path 'data\doom2.wad')) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\BAIXAR_DADOS.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'Falha no download dos dados.' }
}
$dist = Join-Path $PSScriptRoot 'dist\EstouLouco'
if (Test-Path -LiteralPath $dist) { Remove-Item -LiteralPath $dist -Recurse -Force }
New-Item -ItemType Directory -Force -Path $dist | Out-Null
Copy-Item -LiteralPath (Join-Path $bin 'estou-louco.exe'),(Join-Path $bin 'SDL2.dll'),(Join-Path $PSScriptRoot 'JOGAR.bat'),(Join-Path $PSScriptRoot 'README.md'),(Join-Path $PSScriptRoot 'LICENSE.TXT') -Destination $dist
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'scripts'),(Join-Path $PSScriptRoot 'data') -Destination $dist -Recurse
$src = Join-Path $dist 'source'
New-Item -ItemType Directory -Path $src | Out-Null
foreach ($name in @('linuxdoom-1.10','port','scripts','sndserv','ipx','sersrc','CMakeLists.txt','COMPILAR.ps1','COMPILAR.bat','BAIXAR_DADOS.ps1','JOGAR.bat','TESTAR.ps1','TESTAR.bat','EMPACOTAR.ps1','LICENSE.TXT','README.TXT','README.md')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $src -Recurse
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot '.deps\lua-5.4.9.tar.gz') -Destination $src
$sdlLicense = Join-Path $PSScriptRoot '.deps\SDL2-2.32.10\LICENSE.txt'
if (Test-Path -LiteralPath $sdlLicense) { Copy-Item -LiteralPath $sdlLicense -Destination (Join-Path $dist 'SDL2-LICENSE.txt') }
else { throw 'Licenca SDL2 nao encontrada no pacote de desenvolvimento.' }
Write-Host "Pacote portatil: $dist"
