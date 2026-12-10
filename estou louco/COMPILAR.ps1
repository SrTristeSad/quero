param([switch]$NoInstall)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not $env:MSYS2_ROOT) { $env:MSYS2_ROOT = 'C:\msys64' }
$gcc = Join-Path $env:MSYS2_ROOT 'mingw32\bin\gcc.exe'
if (-not (Test-Path -LiteralPath $gcc)) {
    if ($NoInstall) { throw 'GCC i686 nao encontrado.' }
    $bash = Join-Path $env:MSYS2_ROOT 'usr\bin\bash.exe'
    if (-not (Test-Path -LiteralPath $bash)) { throw 'Instale MSYS2 de https://www.msys2.org/ e execute novamente.' }
    & $bash -lc 'pacman -S --needed --noconfirm mingw-w64-i686-gcc'
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $gcc)) { throw 'Falha ao instalar GCC. Atualize MSYS2 com pacman -Syu.' }
}
$env:PATH = (Split-Path -Parent $gcc) + ';' + $env:PATH
$target = & $gcc -dumpmachine
if ($LASTEXITCODE -ne 0 -or $target -notmatch '^i686-') { throw "GCC incorreto: $target" }
$deps = Join-Path $PSScriptRoot '.deps'
$build = Join-Path $PSScriptRoot 'build\direct'
$bin = Join-Path $PSScriptRoot 'build\bin'
New-Item -ItemType Directory -Force -Path $deps,$build,$bin | Out-Null
function Get-Dependency([string]$Url,[string]$Hash,[string]$File) {
    $dest = Join-Path $deps $File
    if (-not (Test-Path -LiteralPath $dest) -or (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $Hash) {
        $part = $dest + '.partial'
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $part
        if ((Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash -ne $Hash) {
            Remove-Item -LiteralPath $part -Force
            throw "SHA256 incorreto: $File"
        }
        Move-Item -LiteralPath $part -Destination $dest -Force
    }
    return $dest
}
$luaTar = Get-Dependency 'https://www.lua.org/ftp/lua-5.4.9.tar.gz' '2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6' 'lua-5.4.9.tar.gz'
$sdlZip = Get-Dependency 'https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-devel-2.32.10-mingw.zip' 'f15cff5fca62ec9381a016ef1d42a95c638cd72d2f226ba5781c76fe43dbd1ac' 'SDL2-devel-2.32.10-mingw.zip'
$luaDir = Join-Path $deps 'lua-5.4.9'
$sdlDir = Join-Path $deps 'SDL2-2.32.10'
if (-not (Test-Path (Join-Path $luaDir 'src\lua.h'))) {
    & (Join-Path $env:SystemRoot "System32\tar.exe") -xf $luaTar -C $deps
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao extrair Lua.' }
}
if (-not (Test-Path (Join-Path $sdlDir 'i686-w64-mingw32\include\SDL2\SDL.h'))) {
    Expand-Archive -LiteralPath $sdlZip -DestinationPath $deps -Force
}
$luaSrc = Join-Path $luaDir 'src'
$sdl = Join-Path $sdlDir 'i686-w64-mingw32'
$sdlInclude = Join-Path $sdl 'include\SDL2'
$sdlLib = Join-Path $sdl 'lib'
$engine = Join-Path $PSScriptRoot 'linuxdoom-1.10'
$port = Join-Path $PSScriptRoot 'port'
$compat = Join-Path $port 'compat.h'
$objects = @()
$compileFailures = New-Object 'System.Collections.Generic.List[string]'
function Compile-Unit($Source,[string]$Group,[string[]]$Flags) {
    $object = Join-Path $build ($Group + '-' + $Source.BaseName + '.o')
    Write-Host ("CC " + $Group + '/' + $Source.Name)
    & $gcc @Flags '-c' $Source.FullName '-o' $object
    if ($LASTEXITCODE -ne 0) {
        $compileFailures.Add("$Group/$($Source.Name)")
        Write-Warning "Erro compilando $Group/$($Source.Name)"
        return
    }
    return $object
}
$engineFlags = @('-O2','-std=gnu89','-DNORMALUNIX','-DEL_SDL_PORT','-fcommon','-fwrapv','-fno-strict-aliasing','-Wno-implicit-function-declaration','-Wno-int-conversion','-Wno-incompatible-pointer-types','-include',$compat,'-I',$engine,'-I',$port,'-I',$luaSrc,'-I',$sdlInclude)
$luaFlags = @('-O2','-std=c99','-I',$luaSrc)
foreach ($src in (Get-ChildItem -LiteralPath $luaSrc -Filter '*.c' -File | Where-Object { $_.Name -notin @('lua.c','luac.c') })) {
    $objects += Compile-Unit $src 'lua' $luaFlags
}
foreach ($src in (Get-ChildItem -LiteralPath $engine -Filter '*.c' -File | Where-Object { $_.Name -notin @('i_system.c','i_video.c','i_sound.c','i_net.c') })) {
    $objects += Compile-Unit $src 'doom' $engineFlags
}
foreach ($src in (Get-ChildItem -LiteralPath $port -Filter '*.c' -File)) {
    $objects += Compile-Unit $src 'port' $engineFlags
}
if ($compileFailures.Count -gt 0) {
    throw ('Arquivos com falha de compilacao: ' + ($compileFailures -join ', '))
}
# Use a response file to avoid the Windows command-line length limit.
$rsp = Join-Path $build 'objects.rsp'
$objects | ForEach-Object { '"' + $_.Replace('\','/') + '"' } | Set-Content -LiteralPath $rsp -Encoding Ascii
$exe = Join-Path $bin 'estou-louco.exe'
& $gcc ('@' + $rsp) '-L' $sdlLib '-lSDL2' '-lm' '-static-libgcc' '-o' $exe
if ($LASTEXITCODE -ne 0) { throw 'Falha na linkagem.' }
Copy-Item -LiteralPath (Join-Path $sdl 'bin\SDL2.dll') -Destination $bin -Force
Write-Host "Compilacao concluida: $exe"
