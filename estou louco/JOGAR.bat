@echo off
setlocal
cd /d "%~dp0"
if not exist "runtime\edge-classic.exe" goto setup
if not exist "runtime\edge_defs.epk" goto setup
if not exist "runtime\mouse-menu-build.txt" goto setup
if not exist "data\freedoom2.wad" goto setup
if not exist "game\estou-louco.wad" goto setup
goto launch
:setup
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0PREPARAR.ps1"
if errorlevel 1 goto fail
:launch
if exist "%~dp0GERAR_CONTEUDO.ps1" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0GERAR_CONTEUDO.ps1"
    if errorlevel 1 goto fail
)
copy /y "%~dp0branding.cfg" "%~dp0runtime\branding.cfg" >nul
pushd "%~dp0runtime"
edge-classic.exe -portable -iwad "%~dp0data\freedoom2.wad" -file "%~dp0game\estou-louco.wad" %*
set "RESULT=%errorlevel%"
popd
exit /b %RESULT%
:fail
echo Falha preparando o jogo. Consulte a mensagem acima.
if not defined CI pause
exit /b 1
