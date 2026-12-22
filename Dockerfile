# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# Mode W (verify-and-wrap): the executable is DHI's traefik, byte for byte. This file adds licence notices and metadata only.
# renovate: datasource=docker depName=dhi.io/traefik versioning=semver-coerced extractVersion=^(?<version>\d+\.\d+)-debian13$
ARG APP_VERSION=3.8

# Stage 1: the same pinned DHI image, used only as a source of the binary to inspect (must equal the final FROM below).
FROM dhi.io/traefik:3.8-debian13@sha256:128600c5ec4967ee25e85a7dbc461d38f99e00978e34eee92e0f2dd9f91b5258 AS upstream

# Stage 2: collect the licence notices of exactly the modules linked into that binary (scripts/collect-notices.sh).
# Fails if the binary's version is not on the APP_VERSION line, or if a module checksum recorded in the binary
# differs from the checksum-database-verified download. Nothing from this stage but text files reaches the image.
FROM dhi.io/golang:1.27-dev@sha256:96d806c2db501bfef331362e2e63e046978fe86702beae0024cf0b243eb03bbd AS notices
ARG APP_VERSION
COPY --from=upstream /usr/bin/traefik /traefik
COPY scripts/collect-notices.sh /collect-notices.sh
# The only step that executes the traefik binary runs without network; the download step below executes no third-party code.
RUN --network=none /traefik version > /traefik-version.txt
RUN sh /collect-notices.sh /traefik /traefik-version.txt /out

FROM dhi.io/traefik:3.8-debian13@sha256:128600c5ec4967ee25e85a7dbc461d38f99e00978e34eee92e0f2dd9f91b5258
ARG APP_VERSION
LABEL org.opencontainers.image.source="https://github.com/D10Scot/traefik-hardened" \
      org.opencontainers.image.title="traefik" \
      org.opencontainers.image.description="traefik reverse proxy: Docker Hardened Images build, verified by digest and re-attested" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.base.name="dhi.io/traefik:3.8-debian13"
COPY --from=notices /out/ /usr/share/doc/traefik/
COPY NOTICES.md /usr/share/doc/traefik/NOTICES.md
USER 65532:65532
EXPOSE 8080 8443
