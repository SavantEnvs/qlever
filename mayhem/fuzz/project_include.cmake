# Injected into upstream's project(QLever) via CMAKE_PROJECT_QLever_INCLUDE (no upstream file is
# edited). Defers adding the fuzz executables until the top-level CMakeLists.txt has defined all
# library targets.
cmake_language(DEFER DIRECTORY ${CMAKE_SOURCE_DIR} CALL include ${CMAKE_SOURCE_DIR}/mayhem/fuzz/fuzzers.cmake)
