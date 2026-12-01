// libFuzzer harness: QLever's Turtle parser (RdfStringParser<TurtleParser<...>>), the parser
// `qlever-index` runs over untrusted .ttl input. The first byte picks the tokenizer: the
// standard-compliant RE2 `Tokenizer` (even) or the relaxed CTRE `TokenizerCtre` (odd); the
// rest is the document. Parse errors are exceptions (ParseException / ad_utility::Exception).
#include <cstddef>
#include <cstdint>
#include <exception>
#include <string_view>

#include "parser/RdfParser.h"
#include "parser/Tokenizer.h"
#include "parser/TokenizerCtre.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  if (size < 1) return -1;
  std::string_view doc(reinterpret_cast<const char*>(data) + 1, size - 1);
  EncodedIriManager encodedIriManager;
  try {
    if (data[0] & 1) {
      RdfStringParser<TurtleParser<TokenizerCtre>>::parseTriplesFromString(
          doc, &encodedIriManager);
    } else {
      RdfStringParser<TurtleParser<Tokenizer>>::parseTriplesFromString(
          doc, &encodedIriManager);
    }
  } catch (const std::exception&) {
  }
  return 0;
}
