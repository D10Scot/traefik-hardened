# SLSA statement

- **Mode:** W (verify-and-wrap), pending the owner's approval. A Docker Hardened Images build of traefik exists (`dhi.io/traefik`) and
  carries signed SLSA Build L3 provenance, a PASSED verification summary (VSA), SBOMs and OpenVEX. A source rebuild (Mode S) was rejected:
  upstream publishes no signature, checksum signature or attestation to anchor a rebuild to, and a rebuild would add a second builder and a
  Node/yarn dependency surface while still trusting the same "pinned commit" root. Mode R (upstream binaries) is strictly weaker.
  What is **not** visible: the debian-13 image installs a DHI-built `.deb` (`traefik-3.8_3.8.3-1`), recorded in the image provenance by
  SHA-256 only, and that package's recipe and source are not public (KD-013). DHI's public Alpine recipe for 3.8.3 pins upstream commit
  `c2f95b0c01003af5c1807f2fe7d1ab75948b8de0` (the `v3.8.3` tag); that the Debian package used the same commit is not verified.
- **SLSA claim:** Designed for L3, not observed: no image has been published and verified yet.
  Publishing runs only from `main`, so nothing is observable until the first pull request merges.
- **Upstream assurance (DHI, observed 2026-12-21 on `dhi.io/traefik:3.8-debian13`, index `sha256:128600c5ec4967ee25e85a7dbc461d38f99e00978e34eee92e0f2dd9f91b5258`,
  traefik 3.8.3, Go 1.27.5):** VSA `verificationResult: PASSED`, `verifiedLevels: ["SLSA_BUILD_LEVEL_3"]`, checked by `verify-bases` for
  linux/amd64 and linux/arm64. Provenance v1 verifies against the key only (no Rekor entry), see known-defects KD-001. Upstream traefik
  itself makes no SLSA claim. How to repeat: [VERIFY-UPSTREAM.md](VERIFY-UPSTREAM.md).
- **What this repository adds:** the central pipeline verifies the DHI attestations by digest on every build (`verify-bases`), scans
  (Trivy + Grype), smoke-tests under the hardened flags, and, on `main`, re-signs and re-attests the exact scanned bytes under the single
  central signer identity. The wrap adds only text (licence notices, `NOTICES.md`) and metadata (labels, `EXPOSE`, `USER`); no executable
  content. Our own attestation therefore means "this exact image was built by the central workflow from this repository", not "we built traefik".
- **Deviations:** see [known-defects.md](known-defects.md).

Signing and attestation happen only inside `D10Scot/hardened-images/.github/workflows/publish-image.yml`,
on GitHub-hosted runners, keyless via GitHub OIDC. This repository can influence the build only
through the declared inputs of that workflow.
