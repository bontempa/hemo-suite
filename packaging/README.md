# Native Linux packaging

Build on a native Linux x86_64 or aarch64 machine matching the image architecture. Use an Ubuntu 24.04 build environment to match upstream CI and the image's glibc; a binary built against a newer system glibc may not run in the image. On Ubuntu, install `bash git python3 coreutils findutils tar clang-18 lld-18 gcc libcrypt-dev libsodium-dev`, and put the installed, checksum-verified **Blood 0.0.25** release on `PATH`. The pinned upstream `.github/scripts/blood.sh` files record the Linux SDK archive checksums. `build.sh` does not install tools; `blood pkg fetch` needs access to the locked upstream Git dependencies (or a populated Blood package cache). For a nonstandard LLVM installation set `BLOOD_CC` and put its `ld.lld` on `PATH`. Use a physical, private `BLOOD_CACHE_DIR` outside the sources if overriding Blood's cache.

From the suite checkout, using `$sources` for the absolute parent directory of the clean Git clones and `$output` for an absolute artifact directory:

```sh
for app in hemodock hemofiles hemovane; do
    ./packaging/build.sh "$app" "$sources/$app" "$output/$app"
    docker build -t "local/$app:dev" -f "packaging/$app.Dockerfile" "$output/$app"
done
```

The clones must match `versions.json`; each output directory must be absent or empty. The script compiles a tracked-only export with `BLOOD_CPU=generic`, verifies the lockfile did not change, and stages the binary, license, source revision and any runtime assets. The image build uses **only** that output directory as its context and installs runtime packages, not a compiler. The native binary and image must have the same architecture.

## Compose contract

All three images run as `10001:10001`. Use a separate network per service if other containers must not reach it; binding a published port to host loopback does not isolate peers on its Docker network. Do not expose these endpoints to a LAN or the Internet. The following examples are Compose `ports` entries; probes run inside the container and all three images include `curl`.

| Service | Host-to-container mapping | HTTP health probe | State and options |
| --- | --- | --- | --- |
| `hemodock` | `127.0.0.1:9121:9121` | `http://127.0.0.1:9121/health` | Writable `/state`; creates a private token there on first start. `HEMODOCK_TOKEN_FILE` selects a provisioned private file. `HEMODOCK_SOCKET` defaults to a nonexistent path; no Engine, action, management or shell access is enabled by default. |
| `hemofiles` | Linux `network_mode: host`, **no `ports`** | `http://127.0.0.1:8765/healthz` | The default command uses a writable `/state`, with three empty demo directories under `/state/demo` and a private token at `/state/token`. `HEMOFILES_TOKEN_FILE` selects an existing private file. Alternatively, pass explicit native arguments for a read-only demo root and provisioned token. |
| `hemovane` | `127.0.0.1:61209:61209` | `http://127.0.0.1:61209/healthz` | No state required. No host mounts or Engine socket; readings reflect what the container can see and are not a host-monitoring guarantee. To persist graph data, give it a writable `/state` and include `--history-dir /state/graphs` in the full Compose command along with `--serve --bind 0.0.0.0 --port 61209`. |

Open Files at **`http://127.0.0.1:8765`**, not `localhost`. The pinned token profile binds IPv4 loopback, checks that both socket endpoints are loopback, accepts only `127.0.0.1:<port>` as HTTP Host, and checks Origin on writes. Standard bridge port forwarding cannot reach this listener. Linux host networking retains the native loopback restriction without a relay. If overriding the Compose command, use `--root /demo --token-file /run/hemofiles-token --port 8765` with the indicated demo directories and provisioned token. The runtime requires `openat2` and `statx` mount IDs (Linux 5.8 or later). The demo directories intentionally share one filesystem; the image does not configure upstream's separate-device `--mounted` profile.

Put writable `/state` on a named volume (or a tmpfs owned by UID/GID `10001`) if using a read-only root filesystem. Separate the state for each service. For local demo login, the operator can read the generated token with `docker compose exec -T SERVICE cat /state/token`; don't put it in Compose, images or logs. If provisioning a token yourself, give UID `10001` read access, use mode `0600` and at least 32 characters. Never put a token inside the Files browsing root.

Dock's default disconnected view cannot manage an Engine. Any future Engine integration is a separate explicit configuration change: socket access itself grants control of the daemon regardless of Docker mount flags. The default image also does not include Docker CLI/Compose, Git or SSH helpers. For one-off Dock CLI invocations, pass the complete CLI argument list as the container command; that bypasses the default launcher options.
