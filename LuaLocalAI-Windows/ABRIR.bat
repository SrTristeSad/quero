@echo off
cd /d "%~dp0"
if not exist "dist\LuaLocalAI\LuaLocalAI.exe" (
 echo Execute COMPILAR.bat primeiro.
 pause
 exit /b 1
)
start "" "%~dp0dist\LuaLocalAI\LuaLocalAI.exe"
