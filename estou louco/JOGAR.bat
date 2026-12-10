@echo off
setlocal
cd /d "%~dp0"
if not defined MSYS2_ROOT set "MSYS2_ROOT=C:\msys64"
set "PATH=%MSYS2_ROOT%\mingw32\bin;%PATH%"
if not exist "build\bin\estou-louco.exe" (
    call COMPILAR.bat
    if errorlevel 1 goto fail
)
if not exist "data\doom2.wad" (
    powershell -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0BAIXAR_DADOS.ps1"
    if errorlevel 1 goto fail
)
set "DOOMWADDIR=data"
if "%~1"=="" (
    "build\bin\estou-louco.exe" -warp 1
) else (
    "build\bin\estou-louco.exe" %*
)
if errorlevel 1 goto fail
exit /b 0
:fail
echo Nao foi possivel iniciar Estou Louco. Veja o erro acima.
pause
exit /b 1
