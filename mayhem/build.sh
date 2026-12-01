#!/usr/bin/env bash
# mayhem/build.sh — QLever fuzz harnesses + upstream RdfParserTest (oracle). Runs as `mayhem` in /mayhem.
#  build/fuzz : the project itself with $SANITIZER_FLAGS + SanCov (-fsanitize=fuzzer-no-link) and
#               DWARF 3; the fuzz targets are injected via CMAKE_PROJECT_QLever_INCLUDE
#               (mayhem/fuzz/project_include.cmake), no upstream file is edited.
#  mayhem/lsan_off.cc (LeakSanitizer off) is linked into every fuzz + standalone binary.
#  build/test : upstream's RdfParserTest gtest binary with the project's normal flags.
# Both build dirs are under build/, which upstream's .gitignore already ignores.
# All FetchContent deps come from /opt/toolchains/deps (mayhem/fetch-deps.sh), fully disconnected.
set -euo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${STANDALONE_FUZZ_MAIN:=/opt/mayhem/StandaloneFuzzTargetMain.c}"
# QLever's sanitized TUs need ~2.5 GiB of RAM each: cap the default parallelism by the memory the
# container may use (cgroup v2/v1 limit, else MemTotal) so a memory-capped rebuild is not OOM-killed.
mem_limit() {
  local m
  m=$(cat /sys/fs/cgroup/memory.max 2>/dev/null || cat /sys/fs/cgroup/memory/memory.limit_in_bytes 2>/dev/null || echo max)
  case "$m" in ''|max|*[!0-9]*) m=$(( $(awk '/MemTotal/{print $2}' /proc/meminfo) * 1024 ));; esac
  echo "$m"
}
_memjobs=$(( $(mem_limit) / (2560 * 1024 * 1024) )); [ "$_memjobs" -ge 1 ] || _memjobs=1
_cpus=$(nproc); [ "$_memjobs" -lt "$_cpus" ] || _memjobs=$_cpus
: "${MAYHEM_JOBS:=$_memjobs}"
: "${COVERAGE_FLAGS=}"
export CC CXX
cd "${SRC:-/mayhem}"

D=/opt/toolchains/deps
DEPS=(
  -DFETCHCONTENT_FULLY_DISCONNECTED=ON
  -DFETCHCONTENT_SOURCE_DIR_GOOGLETEST=$D/googletest-973323ed64a05b128418e7eab67016db5ba049df/src
  -DFETCHCONTENT_SOURCE_DIR_NLOHMANN-JSON=$D/nlohmann-json-3.12.0/src
  -DFETCHCONTENT_SOURCE_DIR_ANTLR=$D/antlr-cc82115a4e7f53d71d9d905caa2c2dfa4da58899/src
  -DFETCHCONTENT_SOURCE_DIR_RANGE-V3=$D/range-v3-aee9ae4edf86f9795697d51e07b184c4129a1777/src
  -DFETCHCONTENT_SOURCE_DIR_SPATIALJOIN=$D/spatialjoin-17a7cfd817e1189a8a27562a03e176cda98ae872/src
  -DFETCHCONTENT_SOURCE_DIR_CTRE=$D/ctre-e34c26ba149b9fd9c34aa0f678e39739641a0d1e/src
  -DFETCHCONTENT_SOURCE_DIR_ABSEIL=$D/abseil-255c84dadd029fd8ad25c5efb5933e47beaa00c7/src
  -DFETCHCONTENT_SOURCE_DIR_S2=$D/s2-a37aba69f14af676e9605cd9515c8aca6cef8342/src
  -DFETCHCONTENT_SOURCE_DIR_FSST=$D/fsst-b228af6356196095eaf9f8f5654b0635f969661e/src
  -DFETCHCONTENT_SOURCE_DIR_RE2=$D/re2-972a15cedd008d846f1a39b2e88ce48d7f166cbd/src
  -DFETCHCONTENT_SOURCE_DIR_URIPARSER=$D/uriparser-04d8b8df5e0c6bf6c06e472540c015943a613bd2/src
  -DFETCHCONTENT_SOURCE_DIR_YAML-CPP=$D/yaml-cpp-0.9.0/src
  -DFETCHCONTENT_SOURCE_DIR_OPENTELEMETRY-CPP=$D/opentelemetry-cpp-2d80af1b1d26e300d9c0f7f51fa360f22c773523/src
)
COMMON=(-G Ninja -DCMAKE_BUILD_TYPE=Release -DLOGLEVEL=INFO -D_NO_TIMING_TESTS=ON
        -DCOMPILER_SUPPORTS_MARCH_NATIVE=FALSE -DUSE_IO_URING=OFF
        -DCMAKE_CXX_SCAN_FOR_MODULES=OFF)

# 1) Sanitized + coverage-instrumented project and fuzz targets.
# Line tables only (still DWARF 3): full -g makes the sanitized tree ~12 GB and each SPARQL
# binary ~900 MB; source-line backtraces only need the line tables.
FFLAGS="$SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -gline-tables-only -Wno-psabi"
cmake -S . -B build/fuzz "${COMMON[@]}" "${DEPS[@]}" \
  -DCMAKE_C_FLAGS="$FFLAGS" -DCMAKE_CXX_FLAGS="$FFLAGS" -DCMAKE_CXX_FLAGS_RELEASE="-O1" \
  -DCMAKE_C_FLAGS_RELEASE="-O1" \
  -DCMAKE_PROJECT_QLever_INCLUDE="$PWD/mayhem/fuzz/project_include.cmake" \
  -DFUZZ_STANDALONE_MAIN="$STANDALONE_FUZZ_MAIN" -DFUZZ_LSAN_OFF="$PWD/mayhem/lsan_off.cc"
FUZZERS=(turtle nquads sparql_query sparql_update query service_json accept_header)
TARGETS=()
for t in "${FUZZERS[@]}"; do TARGETS+=(fuzz_$t fuzz_$t-standalone); done
cmake --build build/fuzz -j"$MAYHEM_JOBS" --target "${TARGETS[@]}"
for t in "${FUZZERS[@]}"; do
  install -m 755 build/fuzz/fuzz/fuzz_$t build/fuzz/fuzz/fuzz_$t-standalone /mayhem/
done

# 2) Upstream's RdfParserTest with the project's normal (unsanitized) flags, for mayhem/test.sh.
cmake -S . -B build/test "${COMMON[@]}" "${DEPS[@]}" \
  -DCMAKE_C_FLAGS="-Wno-psabi $COVERAGE_FLAGS" -DCMAKE_CXX_FLAGS="-Wno-psabi $COVERAGE_FLAGS" \
  -DCMAKE_CXX_FLAGS_RELEASE="-O1" -DCMAKE_C_FLAGS_RELEASE="-O1"
cmake --build build/test -j"$MAYHEM_JOBS" --target RdfParserTest
