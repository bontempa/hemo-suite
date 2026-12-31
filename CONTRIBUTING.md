# Contributing

Report installation and cross-app issues here. For a bug in one tool, use its repository from the [app list](README.md). Include the suite version, CPU architecture, OS, Compose version and the smallest steps to reproduce. Use invented file names and hosts. Do not attach environment files, tokens, private logs or personal data.

For a version bump, pin the published version and multi-platform digest from the app release with:

```sh
bash scripts/pin-images.sh APP=VERSION@sha256:DIGEST [APP=VERSION@sha256:DIGEST ...]
```

Supported apps are `hemodock`, `hemofiles`, `hemogate` (or `hemogate-proxy`), `hemoscout` and `hemovane`. The script updates `versions.json` and `compose.yaml` together, runs `bash scripts/check-images.sh` offline, and restores both files if validation fails. Do not hand-edit only one of those files. `check-images.sh` checks the profile mappings and pins, loopback-only published ports, and that the default configuration has no Docker socket or host data bind mounts beyond the checked example fixtures and private local config directories. Do not add app build steps here. Test with an empty project on both native Linux runners. Keep service permissions opt-in and the default install local. Include a migration note for any persistent format change.
