# Release footprint · v0.1.0

One `docker stats --no-stream` sample per container after startup and health checks in the [release run](https://github.com/bontempa/hemo-suite/actions/runs/52506400956). These are near-idle snapshots, not peak resource requirements or performance under load. No host disks or Docker socket were attached, and no media servers were connected. The image column is Docker’s local Linux AMD64 `.Size` in MiB, not download size or additional disk space after layer sharing.

| App | AMD64 CPU | AMD64 RAM | ARM64 CPU | ARM64 RAM | AMD64 image |
| --- | ---: | ---: | ---: | ---: | ---: |
| hemodock | 0.01% | 1.605 MiB | 0.01% | 1.406 MiB | 137.9 MiB |
| hemofiles | 0.00% | 912 KiB | 0.00% | 808 KiB | 132.4 MiB |
| hemogate | 0.00% | 2.184 MiB | 0.00% | 1.898 MiB | 11.6 MiB |
| hemoscout | 0.01% | 1004 KiB | 0.01% | 948 KiB | 33.0 MiB |
| hemovane | 0.00% | 1.832 MiB | 0.22% | 1.586 MiB | 127.0 MiB |
