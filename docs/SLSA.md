# SLSA statement

- **Mode:** W (verify-and-wrap). A Docker Hardened Images build of traefik exists (`dhi.io/traefik`) and carries signed SLSA Build L3
  provenance, a PASSED verification summary (VSA), SBOMs and OpenVEX. A source rebuild (Mode S) was evaluated and rejected: DHI
  already builds from source at upstream's exact tag commit (`644b1f19cf031ec079cca10fad0c86e5ab7181b7` for v3.8.0) with the current Go
  toolchain, `go/hermetic`, a dependency CVE bump, tests and L3 provenance, whereas upstream publishes nothing to anchor a rebuild
  to (no signed tags, checksums or attestations; OpenSSF Scorecard Signed-Releases 0). A rebuild would trust the same "pinned commit" root,
  add a second builder and a Node/yarn dependency surface, and lose DHI's VEX and patch team. Mode R (upstream binaries) is strictly weaker.
- **SLSA claim:** Designed for L3, not observed: no image has been published and verified yet.
  Publishing runs only from `main`, so nothing is observable until the first pull request merges.
- **Upstream assurance (DHI, observed 2026-11-30 on `dhi.io/traefik:3.8-debian13`, index `sha256:17238058dd7ef49c64d29b520297cee8cc06b27ef4f01ce379cb0fcc5e9b12bc`):**
  VSA `verificationResult: PASSED`, `verifiedLevels: ["SLSA_BUILD_LEVEL_3"]`, builder prefix `https://github.com/docker-hardened-images/`,
  for linux/amd64 and linux/arm64. The VSA and provenance v0.2 verify against the DHI key with transparency-log inclusion; provenance v1
  verifies against the key only (no Rekor entry), see known-defects KD-001. Upstream traefik itself makes no SLSA claim.
- **What this repository adds:** the central pipeline verifies the DHI attestations by digest on every build (`verify-bases`), scans
  (Trivy + Grype), smoke-tests under the hardened flags, and, on `main`, re-signs and re-attests the exact scanned bytes under the single
  central signer identity. The wrap adds only text (licence notices, `NOTICES.md`) and metadata (labels, `EXPOSE`, `USER`); no executable
  content. Our own attestation therefore means "this exact image was built by the central workflow from this repository", not "we built traefik".
- **Deviations:** see [known-defects.md](known-defects.md).

Signing and attestation happen only inside `D10Scot/hardened-images/.github/workflows/publish-image.yml`,
on GitHub-hosted runners, keyless via GitHub OIDC. This repository can influence the build only
through the declared inputs of that workflow.
