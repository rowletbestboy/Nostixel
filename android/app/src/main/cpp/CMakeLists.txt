cmake_minimum_required(VERSION 3.22)

project(nostixel_ffi LANGUAGES CXX)

set(MGBA_DIR ${CMAKE_CURRENT_SOURCE_DIR}/../../../../../third_party/mgba)
set(LIBMGBA_ONLY ON)
set(M_CORE_GBA ON)
set(M_CORE_GB OFF)
set(BUILD_STATIC ON)
set(BUILD_SHARED OFF)
set(BUILD_QT OFF)
set(BUILD_SDL OFF)
set(BUILD_LIBRETRO OFF)
set(BUILD_TEST OFF)
set(BUILD_SUITE OFF)
set(BUILD_CINEMA OFF)
set(BUILD_HEADLESS OFF)
set(BUILD_EXAMPLE OFF)
set(BUILD_PYTHON OFF)
set(BUILD_GL OFF)
set(BUILD_GLES2 OFF)
set(BUILD_GLES3 OFF)
set(ENABLE_DEBUGGERS OFF)
set(ENABLE_SCRIPTING OFF)
set(USE_FFMPEG OFF)
set(USE_ZLIB OFF)
set(USE_MINIZIP OFF)
set(USE_PNG OFF)
set(USE_LIBZIP OFF)
set(USE_SQLITE3 OFF)
set(USE_ELF OFF)
set(USE_LUA OFF)
set(USE_JSON_C OFF)
set(USE_FREETYPE OFF)
set(USE_LZMA OFF)
set(USE_DISCORD_RPC OFF)
set(SKIP_LIBRARY OFF)

add_subdirectory(${MGBA_DIR} ${CMAKE_CURRENT_BINARY_DIR}/mgba)

add_library(nostixel_ffi SHARED
    src/nostixel_bridge.cpp
)

target_include_directories(nostixel_ffi
    PUBLIC
        ${CMAKE_CURRENT_SOURCE_DIR}/include
        ${MGBA_DIR}/include
        ${MGBA_DIR}/src
)

target_link_libraries(nostixel_ffi PRIVATE mgba)
target_compile_definitions(nostixel_ffi PRIVATE M_CORE_GBA ENABLE_VFS ENABLE_DIRECTORIES)

target_compile_features(nostixel_ffi PUBLIC cxx_std_17)
