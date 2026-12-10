@echo off
setlocal
cd /d "%~dp0"
if not exist "runtime\edge-classic.exe" goto setup
if not exist "runtime\edge_defs.epk" goto setup
if not exist "data\freedoom2.wad" goto setup
goto launch
:setup
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0PREPARAR.ps1"
if errorlevel 1 goto fail
:launch
copy /y "%~dp0branding.cfg" "%~dp0runtime\branding.cfg" >nul
pushd "%~dp0runtime"
edge-classic.exe -portable -iwad "%~dp0data\freedoom2.wad" %*
set "RESULT=%errorlevel%"
popd
exit /b %RESULT%
:fail
echo Falha preparando o jogo. Consulte a mensagem acima.
if not defined CI pause
exit /b 1
