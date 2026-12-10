@echo off
setlocal
cd /d "%~dp0"
set "EXE=estou-louco.exe"
if exist "%EXE%" goto data
set "EXE=build\bin\estou-louco.exe"
if exist "%EXE%" goto data
call COMPILAR.bat
if errorlevel 1 goto fail
:data
if exist "data\doom2.wad" goto launch
if not exist "BAIXAR_DADOS.ps1" goto fail
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0BAIXAR_DADOS.ps1"
if errorlevel 1 goto fail
:launch
set "DOOMWADDIR=data"
if "%~1"=="" (
    "%EXE%" -warp 1
) else (
    "%EXE%" %*
)
if errorlevel 1 goto fail
exit /b 0
:fail
echo Nao foi possivel iniciar Estou Louco. Veja a mensagem acima.
if not defined CI pause
exit /b 1
