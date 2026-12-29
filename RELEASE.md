Five local Linux demos with independent profiles. Start with the monitor, then add file browsing, Docker, media scheduling or a local HTTPS proxy. See [installation](https://github.com/bontempa/hemo-suite/blob/v0.1.0/docs/installation.md) for permission requirements and setup.

The images archive for your architecture contains Dock, Files and Vane. Load it using `docker load -i images-amd64.tar.gz` (substitute `arm64` as appropriate). Scout and Gate use their upstream images. Individual native archives contain the Linux executable and assets; extract each and run the binary from its own directory. Verify downloads against SHA256SUMS.

This is a local preview. No shared login, automatic certificate provisioning, Docker socket or host disks by default.
