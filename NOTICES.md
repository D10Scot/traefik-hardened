# Licence notices for this image

This image is [Traefik](https://github.com/traefik/traefik) as built by Docker Hardened Images (DHI), repackaged without
changing any executable. Everything in `/usr/share/doc/traefik/` was added by this repository.

## What is here

| Path | Content |
| --- | --- |
| `LICENSE.md` | Traefik's own licence (MIT, Copyright (c) 2016-2020 Containous SAS; 2020-2025 Traefik Labs), taken from the `github.com/traefik/traefik/v3` module at the version the binary reports. |
| `licenses/<module>@<version>/` | The licence, notice and patent files of every Go module linked into `/usr/bin/traefik`, one directory per module. |
| `licenses/golang-go/LICENSE` | The Go Authors' BSD-3-Clause text, which covers the Go runtime and standard library compiled into the binary. |
| `SOURCES.txt` | Every linked module with its version, its `h1:` checksum (as recorded in the binary and verified against the Go checksum database) and how many licence files were found. |
| `MPL-2.0-modules.txt` | Modules whose licence text is MPL-2.0 (see source availability below). |
| `VERSION`, `BINARY.sha256` | The traefik version and the SHA-256 of `/usr/bin/traefik` the notices were computed from. CI proves they match the running binary. |

The module list is read from the shipped binary (`go version -m /usr/bin/traefik`), not from upstream's `go.mod`, so it
includes the dependency versions DHI actually linked (for example its own bump of `go.etcd.io/etcd/client/pkg/v3`).

## Source availability

* Traefik: <https://github.com/traefik/traefik>, tag `v<VERSION>` (see `VERSION`). MIT: there is no source-offer obligation;
  the obligation is that the copyright and permission notice accompany copies, which `LICENSE.md` satisfies.
* Go modules: the exact source of each module version in `SOURCES.txt` is served by the Go module proxy
  (`https://proxy.golang.org/<module>/@v/<version>.zip`) and verifiable against `sum.golang.org` using the recorded checksum.
* MPL-2.0 modules (`MPL-2.0-modules.txt`): MPL-2.0 requires that recipients can obtain the source of the covered files. The
  source of each listed module at the listed version is available from the location above, and from each module's upstream
  repository. No file of those modules was modified: the binary is DHI's unmodified build.
* The Go runtime and standard library: <https://go.dev/dl/> (source for the Go version reported by `traefik version`).
* Debian packages in the DHI base (`base-files`, `ca-certificates-bundle`, `tzdata`): their copyright files are shipped by DHI
  under `/usr/share/doc/`.

Screening done on the collected texts (2026-12-22): MPL-2.0 text appears in the modules listed in `MPL-2.0-modules.txt`; no module
at traefik 3.8.3 carries a GPL, LGPL, AGPL, EPL or CDDL licence as its primary licence (the only matches are MPL-2.0's own definition of
"Secondary Licenses"). `github.com/opencontainers/go-digest` ships a Creative Commons text for its documentation only (`LICENSE.docs`). Six modules have no licence file at their root (`licence-files=0` in `SOURCES.txt`).

## What is not covered (known gap)

The embedded dashboard (`webui/`) is bundled from npm packages (React and others) into the binary. Their licence notices
are **not** collected here: doing so needs a Node and yarn build stage, which this repository does not run (see
`docs/known-defects.md`, KD-005, and the `9.1-dependency-notices` exception in `hardening.yaml`). Neither the DHI image nor the upstream release image ships them either.
