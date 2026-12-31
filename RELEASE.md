# Hemo Suite 0.3.2

Files speeds up checksum calculation for downloads and resumes. Scout batches ordered backlog requests and verifies history while reading it. Dock avoids repeated history conversions, and Vane parses host snapshots in one pass. Gate stays at 0.1.2.

Hemo Suite 0.3.2 is a configuration-only release. It installs five independently released applications, each pinned by its multi-platform digest in `versions.json` and `compose.yaml`. The suite tests this combination on Linux AMD64 and ARM64. Images and standalone binaries come from the individual app releases; the suite does not build or republish them.

## Quick start

Extract the configuration archive or clone the repository, enter its directory, copy `.env.example` to `.env` and start the default monitor:

```sh
cp -n .env.example .env
docker compose up -d --wait
```

Open <http://127.0.0.1:61209/>. The default remains Hemovane only, with no password and no Docker socket or host data disks. Keep it local.

## Launch all five

With Docker Engine 28+, the Compose plugin, `curl` and OpenSSL, one command prepares the private demo directories and self-signed Gate certificate, starts all five services and probes their health endpoints:

```sh
bash scripts/start-full.sh
```

The script never overwrites an existing `.env`, certificate or private state directory. The `full` profile still runs the limited demos: sample files, generated app tokens, a private Scout config directory and demo HTTPS in front of the monitor. Stop with `docker compose --profile full down`; the Files and Dock named volumes and `local/` state remain.

## Upgrades

From 0.3.1, 0.3.0, 0.2.0 or 0.1.0, keep the same Compose project name, back up app state, keep `local/` and existing named volumes, and replace the suite configuration files with this release. Remove old `HEMODOCK_IMAGE`, `HEMOFILES_IMAGE` and `HEMOVANE_IMAGE` overrides to pick up the defaults pinned by this release. Authentication remains per app. No Docker socket or host disks are granted by default; see `docs/installation.md` for the explicit socket override.
