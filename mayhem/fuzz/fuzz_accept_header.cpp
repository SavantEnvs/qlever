// libFuzzer harness: QLever's HTTP `Accept` header parser (ANTLR grammar +
// AcceptHeaderQleverVisitor, util/http/MediaTypes.cpp), run by qlever-server on the client-controlled
// header of every request, plus the media-type name lookup used for `Content-Type`.
// Malformed headers are reported with exceptions.
#include <cstddef>
#include <cstdint>
#include <exception>
#include <string_view>

#include "util/http/MediaTypes.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  std::string_view header(reinterpret_cast<const char*>(data), size);
  try {
    (void)ad_utility::getMediaTypesFromAcceptHeader(header);
  } catch (const std::exception&) {
  }
  try {
    (void)ad_utility::toMediaType(header);
  } catch (const std::exception&) {
  }
  return 0;
}
