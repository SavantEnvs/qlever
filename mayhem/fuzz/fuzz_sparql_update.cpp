// libFuzzer harness: QLever's SPARQL 1.1 Update parser (INSERT/DELETE DATA, quads, WITH/USING,
// LOAD/CLEAR/DROP...), what qlever-server runs on every untrusted `update=` string.
#define FUZZ_SPARQL_UPDATE 1
#include "util/BlankNodeManager.h"
#include "fuzz_sparql_query.cpp"
