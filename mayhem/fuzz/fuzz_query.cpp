// libFuzzer harness: QLever's whole SPARQL query path through the embeddable public API
// (libqlever, src/libqlever/Qlever.h) — parse, QueryPlanner, the engine operations (joins, sort,
// GROUP BY, OPTIONAL/MINUS, property paths, VALUES/BIND with local vocab, expressions) and the
// result exporters — i.e. what qlever-server does with an untrusted `query=` string.
//
// LLVMFuzzerInitialize builds a small fixed index once (in a fresh directory under $TMPDIR) and
// loads it; that index is only read by queries (Qlever::query never applies updates). Per input:
// the first byte picks the result media type, the rest is the query. The query result cache is
// cleared after every input so each result depends only on that input. Errors are exceptions.
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <exception>
#include <fstream>
#include <memory>
#include <string>

#include "libqlever/Qlever.h"
#include "util/http/MediaTypes.h"
#include "util/memorySize/MemorySize.h"

namespace {
const char* kData = R"ttl(@prefix ex: <http://example.org/> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix geo: <http://www.opengis.net/ont/geosparql#> .
ex:alice a ex:Person ; ex:name "Alice"@en ; ex:age 42 ; ex:knows ex:bob, ex:carol ;
  ex:born "1980-02-29"^^xsd:date ; ex:height 1.68 ; rdfs:label "alice"  .
ex:bob a ex:Person ; ex:name "Bob" ; ex:age "17"^^xsd:int ; ex:knows ex:carol ;
  ex:born "2001-11-30T12:00:00Z"^^xsd:dateTime ; ex:score -3.5e2 .
ex:carol a ex:Person ; ex:name "Carol"@de ; ex:age 31 ; ex:knows ex:alice ; ex:likes _:b1 .
_:b1 ex:name "a blank" ; ex:geom "POINT(7.8 48.0)"^^geo:wktLiteral .
ex:freiburg a ex:City ; ex:name "Freiburg"@de, "Freiburg im Breisgau" ;
  geo:hasGeometry "POLYGON((7.7 47.9, 7.9 47.9, 7.9 48.1, 7.7 48.1, 7.7 47.9))"^^geo:wktLiteral ;
  ex:population 231000 ; ex:flag true .
ex:alice ex:livesIn ex:freiburg . ex:carol ex:livesIn ex:freiburg .
ex:knows rdfs:subPropertyOf ex:relatedTo .
)ttl";

constexpr ad_utility::MediaType kTypes[] = {
    ad_utility::MediaType::sparqlJson, ad_utility::MediaType::tsv,
    ad_utility::MediaType::csv,        ad_utility::MediaType::sparqlXml,
    ad_utility::MediaType::qleverJson, ad_utility::MediaType::turtle,
    ad_utility::MediaType::ntriples,   ad_utility::MediaType::octetStream};

std::unique_ptr<qlever::Qlever> g_qlever;
}  // namespace

extern "C" int LLVMFuzzerInitialize(int*, char***) {
  const char* tmp = std::getenv("TMPDIR");
  std::string tmpl = std::string(tmp && *tmp ? tmp : "/tmp") + "/qlever-fuzz-XXXXXX";
  if (!mkdtemp(tmpl.data())) abort();
  std::string ttl = tmpl + "/data.ttl";
  { std::ofstream(ttl) << kData; }
  qlever::IndexBuilderConfig c;
  c.inputFiles_.push_back({ttl, qlever::Filetype::Turtle, std::nullopt});
  c.baseName_ = tmpl + "/idx";
  c.numThreads_ = 1;
  // Uncompressed vocabulary: the default FSST-compressed one trips UBSan's alignment check inside
  // the third-party fsst dependency (fsst.h:165, misaligned 8-byte store) while the index is
  // built, which would abort every run before the first input.
  c.vocabType_ = ad_utility::VocabularyType{
      ad_utility::VocabularyType::Enum::InMemoryUncompressed};
  qlever::Qlever::buildIndex(c);
  qlever::EngineConfig e{c};
  e.persistUpdates_ = false;
  e.memoryLimit_ = ad_utility::MemorySize::megabytes(512);
  g_qlever = std::make_unique<qlever::Qlever>(e);
  return 0;
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  if (size < 1) return -1;
  auto type = kTypes[data[0] % (sizeof(kTypes) / sizeof(kTypes[0]))];
  std::string q(reinterpret_cast<const char*>(data) + 1, size - 1);
  try {
    std::string result = g_qlever->query(std::move(q), type);
    (void)result;
  } catch (const std::exception&) {
  }
  g_qlever->clearCache();
  return 0;
}
