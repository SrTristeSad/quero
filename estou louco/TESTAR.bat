@echo off
setlocal
cd /d "%~dp0"
set "SDL_VIDEODRIVER=dummy"
set "SDL_AUDIODRIVER=dummy"
call JOGAR.bat -warp 1 -smoketest -nosound
exit /b %errorlevel%
