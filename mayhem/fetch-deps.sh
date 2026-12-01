#!/usr/bin/env bash
# Pre-fetch every CMake FetchContent dependency of QLever at the exact revision pinned in the
# upstream CMakeLists.txt into /opt/toolchains/deps/<name>-<rev>/src, so mayhem/build.sh can
# configure fully disconnected (FETCHCONTENT_SOURCE_DIR_<NAME>). Run once, as root, in the Dockerfile.
set -euo pipefail
D=/opt/toolchains/deps
gitdep() { # name repo sha
  local d="$D/$1-$3/src"
  mkdir -p "$d"; cd "$d"
  git init -q . && git remote add origin "$2"
  git fetch -q --depth 1 origin "$3" && git checkout -q FETCH_HEAD
  git submodule update -q --init --recursive --depth 1 || git submodule update -q --init --recursive
  rm -rf .git
}
gitdep googletest https://github.com/google/googletest.git 973323ed64a05b128418e7eab67016db5ba049df
gitdep antlr https://github.com/antlr/antlr4.git cc82115a4e7f53d71d9d905caa2c2dfa4da58899
gitdep range-v3 https://github.com/joka921/range-v3 aee9ae4edf86f9795697d51e07b184c4129a1777
gitdep spatialjoin https://github.com/ad-freiburg/spatialjoin 17a7cfd817e1189a8a27562a03e176cda98ae872
gitdep ctre https://github.com/hanickadot/compile-time-regular-expressions.git e34c26ba149b9fd9c34aa0f678e39739641a0d1e
gitdep abseil https://github.com/abseil/abseil-cpp.git 255c84dadd029fd8ad25c5efb5933e47beaa00c7
gitdep s2 https://github.com/google/s2geometry.git a37aba69f14af676e9605cd9515c8aca6cef8342
gitdep fsst https://github.com/cwida/fsst.git b228af6356196095eaf9f8f5654b0635f969661e
gitdep re2 https://github.com/google/re2.git 972a15cedd008d846f1a39b2e88ce48d7f166cbd
gitdep uriparser https://github.com/uriparser/uriparser.git 04d8b8df5e0c6bf6c06e472540c015943a613bd2
gitdep opentelemetry-cpp https://github.com/open-telemetry/opentelemetry-cpp 2d80af1b1d26e300d9c0f7f51fa360f22c773523
# nlohmann json: release tarball, verified with the SHA3-224 upstream pins.
d="$D/nlohmann-json-3.12.0/src"; mkdir -p "$d"
curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o /tmp/json.tar.xz https://github.com/nlohmann/json/releases/download/v3.12.0/json.tar.xz
[ "$(openssl dgst -sha3-224 -r /tmp/json.tar.xz | cut -d' ' -f1)" = 0ad805c53f1769489a9c6bdeefd0a36c19f74239785cdb9c4344e8c1 ]
tar -xJf /tmp/json.tar.xz --strip-components=1 -C "$d"; rm -f /tmp/json.tar.xz
# yaml-cpp: release tarball, verified with the SHA256 upstream pins.
d="$D/yaml-cpp-0.9.0/src"; mkdir -p "$d"
curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o /tmp/yaml.tar.gz https://github.com/jbeder/yaml-cpp/archive/refs/tags/yaml-cpp-0.9.0.tar.gz
echo "25cb043240f828a8c51beb830569634bc7ac603978e0f69d6b63558dadefd49a  /tmp/yaml.tar.gz" | sha256sum -c -
tar -xzf /tmp/yaml.tar.gz --strip-components=1 -C "$d"; rm -f /tmp/yaml.tar.gz
chmod -R a+rX,go-w "$D"
