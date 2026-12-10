@echo off
cd /d "%~dp0"
set "LOCALAI_SELFTEST=%TEMP%\LuaLocalAI-selftest.txt"
if exist "%LOCALAI_SELFTEST%" del "%LOCALAI_SELFTEST%"
start "" /wait "%~dp0LuaLocalAI.exe"
if exist "%LOCALAI_SELFTEST%" (type "%LOCALAI_SELFTEST%") else (echo Falha antes de iniciar Lua. Confira DLLs e modelo na mesma pasta.)
pause
