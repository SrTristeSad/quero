@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0COMPILAR.ps1"
if errorlevel 1 (echo Falha na compilacao. Veja a mensagem acima.) else (echo Compilacao concluida.)
pause
