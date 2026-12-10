@echo off
setlocal
cd /d "%~dp0"
if not defined MSYS2_ROOT set "MSYS2_ROOT=C:\msys64"
if not exist "%MSYS2_ROOT%\usr\bin\bash.exe" (
  echo Instale MSYS2 em https://www.msys2.org/ ou configure MSYS2_ROOT.
  exit /b 1
)
set "PATH=%MSYS2_ROOT%\mingw32\bin;%PATH%"
if not exist "%MSYS2_ROOT%\mingw32\bin\gcc.exe" goto deps
if not exist "%MSYS2_ROOT%\mingw32\bin\cmake.exe" goto deps
if not exist "%MSYS2_ROOT%\mingw32\lib\cmake\SDL2\SDL2Config.cmake" goto deps
goto build
:deps
echo Instalando GCC 32 bits, CMake, Ninja e SDL2 pelo MSYS2...
"%MSYS2_ROOT%\usr\bin\bash.exe" -lc "pacman -S --needed --noconfirm mingw-w64-i686-gcc mingw-w64-i686-cmake mingw-w64-i686-ninja mingw-w64-i686-SDL2"
if errorlevel 1 goto fail
:build
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release "-DCMAKE_C_COMPILER=%MSYS2_ROOT%/mingw32/bin/gcc.exe" "-DCMAKE_MAKE_PROGRAM=%MSYS2_ROOT%/mingw32/bin/ninja.exe" "-DCMAKE_PREFIX_PATH=%MSYS2_ROOT%/mingw32"
if errorlevel 1 goto fail
cmake --build build --parallel
if errorlevel 1 goto fail
echo Compilacao concluida: build\bin\estou-louco.exe
exit /b 0
:fail
echo Falha de compilacao. Verifique a mensagem acima. Se necessario, atualize o MSYS2 com pacman -Syu.
exit /b 1
