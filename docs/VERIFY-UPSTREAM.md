# Verifying the DHI base

This is separate from [VERIFY.md](VERIFY.md), which verifies the published image.

The image is a wrap of the Docker Hardened Images build, so the link to upstream is DHI's. The `verify-bases` job checks it on every
build: it verifies DHI's signed SLSA provenance and verification summary for each platform of each `dhi.io` base, by digest, against
the DHI key committed in `D10Scot/hardened-images`. The pinned DHI index digests are in the `Dockerfile` `FROM` lines, and the job
summary lists each attestation digest.

To repeat one check by hand (needs `docker login dhi.io`; `keys/dhi.pub` from `D10Scot/hardened-images`):

```bash
cosign verify "dhi.io/traefik@<attestation digest from the job summary>" --key keys/dhi.pub --insecure-ignore-tlog
```

`--insecure-ignore-tlog` is needed for provenance v1 only, which has no transparency-log entry (known defect KD-001). It weakens the
check to the key signature alone, so use it only for that attestation.
