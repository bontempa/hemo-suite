# Hemo Suite

Five self-hosted tools for one Linux server. Pick the job you need today. Each app works on its own, without a central dashboard or a shared database.

[![Preview of Hemovane, Hemodock, Hemofiles and Hemoscout](assets/hero.webp)](docs/gallery.md)

[Explore the screenshots](docs/gallery.md) · [Watch the 9-second tour](assets/tour.gif) · [Build from source](packaging/README.md)

| I want to… | Start here |
| --- | --- |
| Inspect containers and manage Compose stacks | [Hemodock](https://github.com/bontempa/hemodock#quick-start) |
| Browse, search and transfer files from a phone or computer | [Hemofiles](https://github.com/bontempa/hemofiles#try-it) |
| Watch CPU, memory, disks and processes | [Hemovane](https://github.com/bontempa/hemovane#use) |
| Schedule limited searches for missing media | [Hemoscout](https://github.com/bontempa/hemoscout#start-with-docker-compose) |
| Put HTTPS in front of a local HTTP service | [HemoGate](https://github.com/bontempa/hemogate) |

## Start with one app

For a file manager, try Hemofiles with its sample directory before sharing a disk. For a server overview, run Hemovane natively so it can see host processes. For media automation, start Hemoscout with its Compose example and preview the backlog before enabling searches.

Keep the tools local while you set them up. Each has its own access controls. HemoGate provides HTTPS, not a shared login. See [security](SECURITY.md) before granting access to your files or Docker daemon.

## Development

The apps share [Blood](https://github.com/anomalyco/blood) utilities and interface components through [hemo-core](https://github.com/bontempa/hemo-core). You do not need to install hemo-core. Report app-specific issues in the app repository. Use this repository for cross-app questions and installation feedback.

[Contribute](CONTRIBUTING.md) · [MIT license](LICENSE)
