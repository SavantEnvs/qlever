// libFuzzer harness: QLever's incremental JSON splitter `ad_utility::LazyJsonParser`, which is how
// engine/Service.cpp consumes the SPARQL-results JSON body a remote SERVICE endpoint sends back
// (untrusted network data). The first byte picks the chunk size (1..256) the body is delivered in,
// as an HTTP response arrives in arbitrary pieces; the rest is the body. The parser reports
// malformed input with exceptions (LazyJsonParser::Error, nlohmann::json::exception).
#include <cstddef>
#include <cstdint>
#include <exception>
#include <string>
#include <string_view>
#include <vector>

#include "util/LazyJsonParser.h"

namespace {
cppcoro::generator<std::string_view> yieldInChunks(std::string_view s,
                                                   size_t chunkSize) {
  for (size_t i = 0; i < s.size(); i += chunkSize) {
    co_yield s.substr(i, chunkSize);
  }
}
}  // namespace

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  if (size < 1) return -1;
  size_t chunkSize = static_cast<size_t>(data[0]) + 1;
  std::string body(reinterpret_cast<const char*>(data) + 1, size - 1);
  try {
    size_t n = 0;
    for (const auto& j : ad_utility::LazyJsonParser::parse(
             yieldInChunks(body, chunkSize), {"results", "bindings"})) {
      n += j.size();
    }
    (void)n;
  } catch (const std::exception&) {
  }
  return 0;
}
