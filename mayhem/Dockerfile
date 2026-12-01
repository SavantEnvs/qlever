# syntax=docker/dockerfile:1.7
# Commit image for QLever (SPARQL engine): ASan+UBSan libFuzzer harnesses over the RDF (Turtle,
# N-Quads) and SPARQL (query, update) parsers, end-to-end SPARQL queries via libqlever, SERVICE
# result JSON and the HTTP Accept header, plus upstream's RdfParserTest gtest suite as oracle.
FROM ghcr.io/savantenvs/base:20261023

ARG COMMIT
ARG REPO_URL
ARG SOURCE_DATE_EPOCH
ARG SANITIZER_FLAGS
ARG COVERAGE_FLAGS=
ARG MAYHEM_JOBS=

USER root
RUN [ -n "$SOURCE_DATE_EPOCH" ] && repro-sources-list.sh || true ; \
    apt-get update && apt-get install -yq --no-install-recommends \
      libboost-dev libboost-program-options-dev libboost-iostreams-dev libboost-url-dev \
      libboost-container-dev libicu-dev uuid-dev libzstd-dev libssl-dev pkg-config tzdata \
      ca-certificates curl git openssl xz-utils \
 && rm -rf /var/lib/apt/lists/*
# QLever's CMake FetchContent deps, pinned to the revisions upstream pins (SPEC §6.2 item 19).
COPY --chown=0:0 mayhem/fetch-deps.sh /tmp/fetch-deps.sh
RUN bash /tmp/fetch-deps.sh && rm -f /tmp/fetch-deps.sh

USER mayhem
WORKDIR /mayhem
COPY --chown=2000:2000 . /mayhem

RUN if [ -x /opt/mayhem/ccache/prefill ]; then /opt/mayhem/ccache/prefill bash mayhem/build.sh; \
    else bash mayhem/build.sh; fi
RUN if [ -f mayhem/test.sh ]; then bash mayhem/test.sh; else echo "no mayhem/test.sh"; fi

LABEL org.opencontainers.image.source="${REPO_URL}" \
      org.opencontainers.image.revision="${COMMIT}" \
      rlenv.tier="commit" \
      rlenv.source_date_epoch="${SOURCE_DATE_EPOCH}" \
      rlenv.user="mayhem"
USER mayhem
WORKDIR /mayhem
