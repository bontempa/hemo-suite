# Hemo Suite

Five self-hosted tools for one Linux server, plus optional [HemoIndex](https://github.com/bontempa/hemoindex). Pick the job you need today. Each app works on its own, without a central dashboard or a shared database.

[Installation](docs/installation.md) · [Release downloads](https://github.com/bontempa/hemo-suite/releases/latest) · [CPU, memory and image sizes](docs/footprint.md)

## Try it on Linux

With Docker Engine 28+ and the Compose plugin on AMD64 or ARM64:

```sh
git clone https://github.com/bontempa/hemo-suite.git
cd hemo-suite
cp .env.example .env
docker compose up -d --wait
```

Open **<http://127.0.0.1:61209/>** on the same machine. This starts only Hemovane, with a container view and no password. Keep it on a trusted machine. Stop with `docker compose down`.

To launch all five limited demos with one command, including a private Scout config directory and a generated demo Gate certificate under `local/`:

```sh
bash scripts/start-full.sh
```

The launcher checks its prerequisites, never overwrites existing state, and still attaches no Docker socket and mounts no host data disk. Stop with `docker compose --profile full down`.

To add [sample files](docs/installation.md#browse-sample-files) or the [Docker dashboard](docs/installation.md#open-the-docker-dashboard-without-a-socket) individually, follow the token instructions. The [full profile](docs/installation.md#run-or-stop-all-five) starts all five demos with one command. Nothing mounts your disks or Docker socket by default.

[![Preview of Hemovane, Hemodock, Hemofiles and Hemoscout](assets/hero.webp)](docs/gallery.md)

[Explore the screenshots](docs/gallery.md) · [Watch the 9-second tour](assets/tour.gif) · [App releases](#app-releases)

| I want to… | Start here |
| --- | --- |
| Inspect containers and manage Compose stacks | [Hemodock](https://github.com/bontempa/hemodock#quick-start) |
| Browse, search and transfer files from a phone or computer | [Hemofiles](https://github.com/bontempa/hemofiles#try-it) |
| Watch CPU, memory, disks and processes | [Hemovane](https://github.com/bontempa/hemovane#use) |
| Schedule limited searches for missing media | [Hemoscout](https://github.com/bontempa/hemoscout#start-with-docker-compose) |
| Run an optional indexer service | [HemoIndex](docs/installation.md#optional-hemoindex) |
| Put HTTPS in front of a local HTTP service | [HemoGate](https://github.com/bontempa/hemogate) |

## Start with one app

For a file manager, try Hemofiles with its sample directory before sharing a disk. For a server overview, run Hemovane natively so it can see host processes. For media automation, start Hemoscout with its Compose example and preview the backlog before enabling searches.

Keep the tools local while you set them up. Each has its own access controls. HemoGate provides HTTPS, not a shared login. See [security](SECURITY.md) before granting access to your files or Docker daemon.

## App releases

Each app builds and publishes its own images and binaries. For a standalone install, download directly from [Dock](https://github.com/bontempa/hemodock/releases), [Files](https://github.com/bontempa/hemofiles/releases), [Gate](https://github.com/bontempa/hemogate/releases), [Scout](https://github.com/bontempa/hemoscout/releases) or [Vane](https://github.com/bontempa/hemovane/releases). Build instructions live with each app.

Suite releases contain just the configuration, examples and [tested image versions](versions.json). The Compose file pins the exact images, so a new app release does not silently change your installation. For upgrades, read the [release and migration notes](RELEASE.md).

## Development

The apps share [Blood](https://github.com/anomalyco/blood) utilities and interface components through [hemo-core](https://github.com/bontempa/hemo-core). You do not need to install hemo-core. Report app-specific issues in the app repository. Use this repository for cross-app questions and installation feedback.

[Contribute](CONTRIBUTING.md) · [MIT license](LICENSE)
