# Fuzz targets (see mayhem/build.sh), each built twice: `fuzz_<t>` links libFuzzer
# (-fsanitize=fuzzer) and `fuzz_<t>-standalone` links LLVM's run-once driver
# (FUZZ_STANDALONE_MAIN, a C file) as a non-fuzzer reproducer.
set(_fz ${CMAKE_SOURCE_DIR}/mayhem/fuzz)
set(_libs_turtle rdfParser)
set(_libs_nquads rdfParser)
set(_libs_sparql_query sparqlParser engine sparqlExpressions)
set(_libs_sparql_update sparqlParser engine sparqlExpressions)
set(_libs_query qlever sparqlParser engine qlever_util index)
set(_libs_service_json qlever_util engine)
set(_libs_accept_header mediaTypes engine)
foreach(_t turtle nquads sparql_query sparql_update query service_json accept_header)
  add_executable(fuzz_${_t} ${_fz}/fuzz_${_t}.cpp ${FUZZ_LSAN_OFF})
  target_link_options(fuzz_${_t} PRIVATE -fsanitize=fuzzer)
  qlever_target_link_libraries(fuzz_${_t} ${_libs_${_t}})
  add_executable(fuzz_${_t}-standalone ${_fz}/fuzz_${_t}.cpp ${FUZZ_LSAN_OFF}
                 ${FUZZ_STANDALONE_MAIN})
  qlever_target_link_libraries(fuzz_${_t}-standalone ${_libs_${_t}})
  set_target_properties(fuzz_${_t} fuzz_${_t}-standalone PROPERTIES
                        RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/fuzz)
endforeach()
