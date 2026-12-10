cmake_minimum_required(VERSION 3.20)
project(EstouLouco VERSION 0.1.0 LANGUAGES C)
# LinuxDOOM 1.10 uses pointer-sized integers and serialized 32-bit layouts.
# Keep its ABI rather than silently generating an unsafe 64-bit binary.
if(NOT CMAKE_SIZEOF_VOID_P EQUAL 4)
    message(FATAL_ERROR "Use a 32-bit GCC toolchain (MSYS2 MINGW32 on Windows).")
endif()
if(NOT CMAKE_C_COMPILER_ID STREQUAL "GNU")
    message(FATAL_ERROR "This initial port requires GCC.")
endif()
find_package(SDL2 2.0.18 CONFIG REQUIRED)
include(FetchContent)
FetchContent_Declare(lua_src
    URL https://www.lua.org/ftp/lua-5.4.9.tar.gz
    URL_HASH SHA256=2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6)
FetchContent_MakeAvailable(lua_src)
file(GLOB LUA_SOURCES CONFIGURE_DEPENDS "${lua_src_SOURCE_DIR}/src/*.c")
list(FILTER LUA_SOURCES EXCLUDE REGEX "/(lua|luac)\\.c$")
add_library(lua_runtime STATIC ${LUA_SOURCES})
target_include_directories(lua_runtime PUBLIC "${lua_src_SOURCE_DIR}/src")
set_target_properties(lua_runtime PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED YES)
if(UNIX)
    target_compile_definitions(lua_runtime PRIVATE LUA_USE_POSIX)
    target_link_libraries(lua_runtime PUBLIC m ${CMAKE_DL_LIBS})
endif()
file(GLOB DOOM_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/linuxdoom-1.10/*.c")
list(FILTER DOOM_SOURCES EXCLUDE REGEX "/i_(system|video|sound|net)\\.c$")
add_executable(estou-louco ${DOOM_SOURCES}
    port/i_system_sdl.c port/i_video_sdl.c port/i_net_local.c port/i_sound_sdl.c port/lua_game.c)
target_include_directories(estou-louco PRIVATE linuxdoom-1.10 port)
target_compile_definitions(estou-louco PRIVATE NORMALUNIX EL_SDL_PORT)
target_compile_options(estou-louco PRIVATE -std=gnu89 -fcommon -fwrapv -fno-strict-aliasing
    -Wno-implicit-function-declaration -Wno-int-conversion -Wno-incompatible-pointer-types
    -include "${CMAKE_CURRENT_SOURCE_DIR}/port/compat.h")
target_link_libraries(estou-louco PRIVATE SDL2::SDL2 lua_runtime m)
set_target_properties(estou-louco PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
if(WIN32)
    target_link_options(estou-louco PRIVATE -static-libgcc)
endif()
