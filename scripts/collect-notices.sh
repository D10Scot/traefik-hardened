#!/bin/sh
# Collect the licence notices of exactly the code linked into the shipped traefik binary (STANDARD 9.1).
#
# Usage: collect-notices.sh <traefik binary> <file with its `version` output> <output dir>      (env: APP_VERSION = the major.minor line, for example 3.8)
#
# Runs only in the non-final "notices" build stage, never in the final image. It
#   1. asserts the binary's own version belongs to the declared APP_VERSION line (drift guard),
#   2. reads the module list from the binary (`go version -m`), i.e. the modules DHI actually linked,
#      including DHI's own dependency bumps, not the list in upstream's go.mod,
#   3. downloads each module at that exact version through the Go module proxy; the toolchain verifies
#      every module zip against the Go checksum database, and this script additionally asserts the h1
#      checksum the binary recorded equals the one the download produced,
#   4. copies each module's licence, notice and patent files, plus traefik's own LICENSE.md.
# It writes VERSION and BINARY.sha256 so the smoke test can prove the notices describe the shipped binary.
set -eu

U="usage: collect-notices.sh <binary> <version file> <outdir>"
BIN="${1:?${U}}"
VERSION_FILE="${2:?${U}}"
OUT="${3:?${U}}"
LINE="${APP_VERSION:?APP_VERSION (major.minor) is required}"

unset GONOSUMDB GONOSUMCHECK GOPRIVATE GONOPROXY GOINSECURE
# The pipe (not a comma) falls back to the module's source host on any proxy error. proxy.golang.org redirects some zips to
# storage.googleapis.com, a shared host the build egress deliberately does not allow. GOSUMDB verifies either way.
export GOFLAGS=-mod=readonly GOTOOLCHAIN=local GOPROXY='https://proxy.golang.org|direct' GOSUMDB=sum.golang.org GOPATH=/tmp/gopath

die() { echo "collect-notices: $*" >&2; exit 1; }

# 1. version drift guard
ver="$(sed -n 's/^Version:[[:space:]]*//p' "${VERSION_FILE}")"
case "${ver}" in
  [0-9]*.[0-9]*.[0-9]*) ;;
  *) die "could not read a x.y.z version from the output of '${BIN} version' (got '${ver}')" ;;
esac
case "${ver}" in
  "${LINE}".*) ;;
  *) die "binary is traefik ${ver} but the Dockerfile APP_VERSION is ${LINE}: bump APP_VERSION with the FROM tag" ;;
esac

# 2. effective module list from the binary: "path version sum"; a replacement wins; a local replacement is part of traefik itself
tab="$(printf '\t')"
go version -m "${BIN}" > /tmp/gvm
: > /tmp/from-binary.txt
pp=""; pv=""; ps=""
emit() { if [ -n "${pp}" ]; then printf '%s %s %s\n' "${pp}" "${pv}" "${ps}" >> /tmp/from-binary.txt; fi; pp=""; pv=""; ps=""; }
while IFS="${tab}" read -r kind path v sum; do
  case "${kind}" in
    dep) emit; pp="${path}"; pv="${v}"; ps="${sum}" ;;
    '=>') case "${path}" in ./*|../*) pp=""; pv=""; ps="" ;; *) pp="${path}"; pv="${v}"; ps="${sum}" ;; esac ;;
    *) emit ;;
  esac
done < /tmp/gvm
emit
sort -u -o /tmp/from-binary.txt /tmp/from-binary.txt
n="$(wc -l < /tmp/from-binary.txt)"
[ "${n}" -ge 100 ] || die "only ${n} modules found in the binary; refusing (parser or binary changed)"

# 3. download at exact versions and compare checksums
args=""
while read -r p v s; do
  case "${s}" in h1:*) ;; *) die "module ${p}@${v} has no h1 checksum in the binary" ;; esac
  args="${args} ${p}@${v}"
done < /tmp/from-binary.txt
# shellcheck disable=SC2086
go mod download -json ${args} > /tmp/dl.json || {
  grep '"Error":' /tmp/dl.json >&2 || true   # -json reports failures on stdout, so print them or they are lost
  die "module download failed"
}
# one JSON object per module with fields in the order Path, Version, Dir, Sum (asserted by the comparison below)
sed -n 's/^[[:space:]]*"\(Path\|Version\|Dir\|Sum\)": "\(.*\)",*$/\2/p' /tmp/dl.json > /tmp/dl.fields
: > /tmp/resolved.txt
while read -r p && read -r v && read -r d && read -r s; do
  printf '%s %s %s %s\n' "${p}" "${v}" "${s}" "${d}" >> /tmp/resolved.txt
done < /tmp/dl.fields
cut -d' ' -f1-3 /tmp/resolved.txt | sort -u > /tmp/resolved-sums.txt
if ! diff /tmp/from-binary.txt /tmp/resolved-sums.txt > /tmp/sumdiff.txt; then
  head -20 /tmp/sumdiff.txt >&2
  die "module checksums recorded in the binary differ from the verified downloads"
fi

# 4. collect
mkdir -p "${OUT}/licenses"
: > "${OUT}/SOURCES.txt"
missing=0
while read -r p v s dir; do
  found=0
  for f in "${dir}"/LICENSE* "${dir}"/LICENCE* "${dir}"/COPYING* "${dir}"/NOTICE* "${dir}"/PATENTS*; do
    if [ -f "${f}" ]; then
      install -D -m 0444 "${f}" "${OUT}/licenses/${p}@${v}/$(basename "${f}")"
      found=$((found + 1))
    fi
  done
  [ "${found}" -gt 0 ] || missing=$((missing + 1))
  printf '%s %s %s licence-files=%s\n' "${p}" "${v}" "${s}" "${found}" >> "${OUT}/SOURCES.txt"
done < /tmp/resolved.txt
echo "collect-notices: ${n} modules, ${missing} without a licence file at the module root"

# traefik itself (MIT) at the version the binary reports, checksum-database verified
tdir="$(go mod download -json "github.com/traefik/traefik/v3@v${ver}" | sed -n 's/^[[:space:]]*"Dir": "\(.*\)",*$/\1/p')"
[ -f "${tdir}/LICENSE.md" ] || die "traefik v${ver} module has no LICENSE.md"
install -D -m 0444 "${tdir}/LICENSE.md" "${OUT}/LICENSE.md"

# Go runtime (BSD-3): the DHI toolchain image ships no GOROOT/LICENSE; the vendored x/sys carries the same Go Authors text
install -D -m 0444 "$(go env GOROOT)/src/cmd/vendor/golang.org/x/sys/LICENSE" "${OUT}/licenses/golang-go/LICENSE"

# MPL-2.0 modules: list them so NOTICES.md can point at their sources
grep -rl "Mozilla Public License" "${OUT}/licenses" 2>/dev/null | sed "s#^${OUT}/licenses/##; s#/[^/]*\$##" | sort -u > "${OUT}/MPL-2.0-modules.txt" || true

printf '%s\n' "${ver}" > "${OUT}/VERSION"
(cd "$(dirname "${BIN}")" && sha256sum "$(basename "${BIN}")") | sed 's#  .*#  /usr/bin/traefik#' > "${OUT}/BINARY.sha256"
echo "collect-notices: traefik ${ver}, $(wc -l < "${OUT}/MPL-2.0-modules.txt") MPL-2.0 module(s)"
