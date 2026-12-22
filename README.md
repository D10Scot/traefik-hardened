# traefik-hardened

- **Mode:** W (verify-and-wrap)
- **SLSA claim:** Designed for L3, not observed: no image has been published and verified yet.
- **Image:** `ghcr.io/d10scot/traefik`

[Traefik](https://github.com/traefik/traefik) as built by [Docker Hardened Images](https://hub.docker.com/hardened-images/catalog/dhi/traefik)
(DHI; `dhi.io/traefik`, a from-source build with signed SLSA Build L3 provenance), verified by digest on every build, scanned,
smoke-tested under hardened flags, and re-signed and re-attested by the central pipeline in
[D10Scot/hardened-images](https://github.com/D10Scot/hardened-images). **The executable is DHI's, byte for byte.** This repository
adds only licence notices and metadata. Why this and not a rebuild: [docs/SLSA.md](docs/SLSA.md). Platforms: linux/amd64 and linux/arm64.

This image is not made or endorsed by Docker or Traefik Labs.
Docker and the Docker logo are trademarks or registered trademarks of Docker, Inc. in the United States and/or other countries.

Runs as `65532:65532` on a read-only root filesystem with all capabilities dropped. No shell, no package manager.

## Run

```bash
docker run -d --name traefik \
  --read-only \
  --tmpfs /tmp:size=64m,mode=1777 \
  --cap-drop ALL \
  --security-opt no-new-privileges=true \
  --user 65532:65532 \
  -e TRAEFIK_ENTRYPOINTS_WEB_ADDRESS=:8080 \
  -e TRAEFIK_ENTRYPOINTS_WEBSECURE_ADDRESS=:8443 \
  -p 127.0.0.1:8080:8080 \
  -p 127.0.0.1:8443:8443 \
  ghcr.io/d10scot/traefik:latest
```

Compose (mirrors `hardening.yaml`: user, `read_only`, `writable`, `cap_add: []`, `ports`):

```yaml
services:
  traefik:
    image: ghcr.io/d10scot/traefik:latest
    user: "65532:65532"
    read_only: true
    environment:
      TRAEFIK_ENTRYPOINTS_WEB_ADDRESS: ":8080"
      TRAEFIK_ENTRYPOINTS_WEBSECURE_ADDRESS: ":8443"
    tmpfs:
      - /tmp:size=64m,mode=1777
    cap_drop:
      - ALL
    security_opt:
      - no-new-privileges:true
    ports:
      - "127.0.0.1:8080:8080"
      - "127.0.0.1:8443:8443"
```

The image's default entrypoint listens on `:80` only; the two `TRAEFIK_ENTRYPOINTS_*` variables above move it to the unprivileged ports that are published. Or mount your own static config.

Verify before running: [docs/VERIFY.md](docs/VERIFY.md). The DHI base one level down: [docs/VERIFY-UPSTREAM.md](docs/VERIFY-UPSTREAM.md).

Things to know when you deploy it:

* **Ports.** The image `EXPOSE`s 8080 and 8443 and the smoke test uses `web=:8080`, `websecure=:8443`. Keep entrypoints at 1024 or above
  inside the container and map them (`-p 80:8080 -p 443:8443`). Binding 80/443 inside the container as UID 65532 (for example with host
  networking) needs `--cap-add NET_BIND_SERVICE`, and that path is not smoke-tested.
* **Writable paths.** Only `/tmp` (tmpfs) is declared. ACME storage (`acme.json`) and `/plugins-storage` (if you use plugins) need a volume
  owned by `65532:65532`. Mount static and dynamic config read-only.
* **Docker provider.** Reading `docker.sock` as UID 65532 needs `--group-add <socket gid>`, or better a socket proxy. This is a
  deployment concern and is not tested here.
* **Health check.** The image has no `HEALTHCHECK` (it works only when `ping` is enabled). With ping enabled on an entrypoint:

  ```yaml
  # add under the compose service above
  healthcheck:
    test: ["CMD", "/usr/bin/traefik", "healthcheck", "--ping"]
    interval: 30s
  ```

## How patches arrive

Patch automation has **not been observed** on this repository, and the central, self-hosted Renovate (shared preset
`renovate/image.json`) does not pick it up until this packaging is on `main`. From central `v0.3.0` it makes real writes (it is no
longer a dry run). It is configured to bump `dhi.io/traefik:3.8-debian13`
digests (no release-age wait; traefik patch releases and DHI rebuilds arrive this way) and automerge them after green required checks,
and to leave a minor bump (`3.9`) for review: it must change `APP_VERSION` and both `FROM` lines together, and the build fails closed
otherwise. A weekly rebuild and rescan reuse the pinned digests, so they report new CVEs but do not move the base. See
[docs/known-defects.md](docs/known-defects.md) KD-004.

## Licence

The packaging in this repository is MIT licensed ([LICENSE](LICENSE)).

Upstream [traefik/traefik](https://github.com/traefik/traefik) is MIT licensed (Copyright (c) 2016-2020 Containous SAS; 2020-2025 Traefik Labs).
MIT has no source-offer obligation; its one obligation is that the copyright and permission notice travel with copies, which this image
satisfies by shipping upstream's `LICENSE.md` at `/usr/share/doc/traefik/LICENSE.md`. The binary statically links Go modules and the Go
runtime; the licence, notice and patent files of every linked module (read from the binary, not from upstream's `go.mod`) are shipped under
`/usr/share/doc/traefik/licenses/`, with source locations for MPL-2.0 modules in `/usr/share/doc/traefik/NOTICES.md` ([NOTICES.md](NOTICES.md)).
The notices for the npm packages bundled into the dashboard are not collected (KD-005, exception `9.1-dependency-notices`, owner acceptance pending). DHI's build definitions are Apache-2.0;
the packages inside the image stay under their upstream licences.
