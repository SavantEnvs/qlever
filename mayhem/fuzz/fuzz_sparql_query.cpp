// libFuzzer harness: QLever's SPARQL 1.1 query parser (ANTLR grammar + SparqlQleverVisitor ->
// ParsedQuery), i.e. what qlever-server runs on every untrusted `query=` string.
#include <cstddef>
#include <cstdint>
#include <exception>
#include <string>

#include <absl/base/no_destructor.h>

#include "global/Id.h"
#include "index/vocabulary/EncodedIriManager.h"
#include "parser/SparqlParser.h"
#include "util/Allocator.h"
#include "util/AllocatorWithLimit.h"
#include "util/memorySize/MemorySize.h"

// The allocator owner is created once and never mutated by an input (as in upstream's
// test/util/AllocatorTestHelpers.h); each parse gets a non-owning copy.
static ad_utility::AllocatorWithLimit<Id> allocator() {
  static const absl::NoDestructor<ad_utility::AllocatorWithLimit<Id>> owner{
      qlever::makeAllocatorWithLimit<Id>(ad_utility::MemorySize::max())};
  return owner->nonOwningCopy();
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  std::string input(reinterpret_cast<const char*>(data), size);
  EncodedIriManager encodedIriManager;
  try {
#ifdef FUZZ_SPARQL_UPDATE
    ad_utility::BlankNodeManager blankNodeManager;
    SparqlParser::parseUpdate(&blankNodeManager, &encodedIriManager, allocator(),
                              std::move(input));
#else
    SparqlParser::parseQuery(&encodedIriManager, allocator(), std::move(input));
#endif
  } catch (const std::exception&) {
  }
  return 0;
}
