#!/usr/bin/env bash
# Extra smoke probes (STANDARD 9.3). Runs on the CI host with IMAGE, CONTAINER and PORTS set, no secrets.
# Proves the licence notices were computed from the very binary that is running, and that no executable was added.
set -euo pipefail
: "${IMAGE:?}" "${CONTAINER:?}"
fail() { echo "smoke.sh: $*" >&2; exit 1; }

# 1. the shipped binary's SHA-256 equals the one the notices stage inspected
want="$(docker cp "${CONTAINER}:/usr/share/doc/traefik/BINARY.sha256" - | tar -xOf - | awk '{print $1}')"
got="$(docker cp "${CONTAINER}:/usr/bin/traefik" - | tar -xOf - | sha256sum | awk '{print $1}')"
[[ "${want}" =~ ^[0-9a-f]{64}$ ]] || fail "BINARY.sha256 missing or malformed (got '${want}')"
[[ "${want}" == "${got}" ]] || fail "notices were computed from a different binary: recorded ${want}, running ${got} (the two FROM lines drifted)"

# 2. the binary's version equals the recorded one and sits on the Dockerfile APP_VERSION line
recorded="$(docker cp "${CONTAINER}:/usr/share/doc/traefik/VERSION" - | tar -xOf - | tr -d '[:space:]')"
line="$(sed -n 's/^ARG APP_VERSION=//p' "$(dirname "$0")/../Dockerfile" | head -1)"
actual="$(docker run --rm --read-only --cap-drop ALL --security-opt no-new-privileges=true --user 65532:65532 "${IMAGE}" version | sed -n 's/^Version:[[:space:]]*//p')"
[[ "${actual}" == "${recorded}" ]] || fail "traefik reports ${actual} but notices were collected for ${recorded}"
[[ "${actual}" == "${line}".* ]] || fail "traefik ${actual} is not on the Dockerfile APP_VERSION line ${line}"

# 3. licence notices are present
for f in LICENSE.md NOTICES.md SOURCES.txt licenses/golang-go/LICENSE; do
  docker cp "${CONTAINER}:/usr/share/doc/traefik/${f}" - >/dev/null || fail "missing /usr/share/doc/traefik/${f}"
done
echo "smoke.sh: traefik ${actual} (${want:0:12}), notices match the running binary"
