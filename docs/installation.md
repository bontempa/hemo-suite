# Install Hemo Suite on Linux

Use rootful Docker Engine 28 or later, the Docker Compose plugin, `curl` and OpenSSL. These instructions assume the Docker daemon runs on the same Linux machine, without user-namespace remapping. Hemofiles and HemoGate use Linux host networking but bind their listeners to `127.0.0.1`. The other services listen on separate Docker bridge networks and publish only to `127.0.0.1`. Do not enable direct routing to these bridges or attach untrusted containers to them. Loopback is not an authentication boundary against other local users.

## Start the default demo

From the checkout root, copy the example once, then start Hemovane:

```sh
cp -n .env.example .env

docker compose config --services  # hemovane
docker compose up -d --wait
curl --noproxy '*' -fsS http://127.0.0.1:61209/healthz
```

Open <http://127.0.0.1:61209/>. The demo does not open a Docker socket, mount a host data directory, or persist metrics. Some kernel counters describe the host, while process, mount and network views are constrained by the container. This is not a complete host monitor. No password is configured: keep it local. For full host readings, privileged hardware collectors, or persistent history, see the [Hemovane documentation](https://github.com/bontempa/hemovane#use).

`.env.example` selects the `monitor` profile. Without that file, explicitly name a service (for example, `docker compose up -d --wait hemovane`) or select a profile. Explicit service targets start only the named services in this bundle. To pick host ports or use locally built images, edit `.env`. No credentials belong in that file. All five images come from the individual apps. The [version manifest](../versions.json) records the tested combination. An image override replaces the pin for that app.

| Profile | Service | Default local URL | Before first start |
| --- | --- | --- | --- |
| `monitor` | `hemovane` | `http://127.0.0.1:61209/` | None |
| `files` | `hemofiles` | `http://127.0.0.1:8765/` | None; generates a token |
| `dock` | `hemodock` | `http://127.0.0.1:9121/` | None; generates a token |
| `scout` | `hemoscout` | `http://127.0.0.1:8877/` | Private config/state directory; choose a password after start |
| `gate` | `hemogate` | `https://gate.test:19443/` | Demo TLS certificate and an HTTP upstream on host loopback |
| `full` | All five | Same as above | Run `bash scripts/start-full.sh`; it prepares the prerequisites and starts all five |

## Optional HemoIndex

[HemoIndex](https://github.com/bontempa/hemoindex) is an independent, opt-in service. It is not included in the default monitor or the `full` five-app profile. Its [standalone Compose file](../examples/compose.hemoindex.yaml) uses a separate project; do not merge it with the suite Compose file. It publishes only to host loopback. Loopback does not protect against other local users; remote access needs a separately secured arrangement.

Start with an imported `hemoindex.db` in a private state directory and a separate key file on the Docker daemon host, following the HemoIndex documentation for key creation, configuration, security and backup. The container runs as UID/GID 65532: it must be able to traverse the paths, read the key and write the state directory, including SQLite journal/WAL files. Keep the key outside Git and back it up separately. Never run multiple writers against the same state directory.

Set these variables in your shell or a protected local environment file (do not commit it):

```sh
export HEMOINDEX_DATA_DIR=/absolute/path/to/private-state
export HEMOINDEX_KEY_FILE=/absolute/path/to/private-key
export HEMOINDEX_PORT=9876
export HEMOINDEX_ORIGIN=http://127.0.0.1:9876
```

Set the origin to the exact browser-facing scheme, host and port. If the port changes, change the origin to match. From the suite root:

```sh
docker compose -p hemoindex -f examples/compose.hemoindex.yaml config
docker compose -p hemoindex -f examples/compose.hemoindex.yaml up -d
docker compose -p hemoindex -f examples/compose.hemoindex.yaml ps
```

The separate file uses a read-only root, dropped capabilities and a read-only key mount. `config` validates the Compose model, not permissions, readiness or connectivity. Stopping this project does not stop the suite; preserve its state. See the HemoIndex documentation for its access model before use.

## Browse sample files

Hemofiles creates a private token on its named volume the first time it starts. Run the following, then use the token in your browser. Keep it out of logs and chat.

```sh
docker compose up -d --wait hemofiles
curl --noproxy '*' -fsS http://127.0.0.1:8765/healthz
docker compose --profile files exec -T hemofiles cat /state/token
```

Open <http://127.0.0.1:8765/> (use that IP, not `localhost`) and sign in with the token. Open any of the three example files. The demo mount is read-only, so uploads, moves and deletion are not part of this demo.

The token listener checks the local and remote socket addresses and requires the exact IPv4 loopback Host and HTTP Origin. Bridge port publishing and the Gate HTTPS demo are not substitutes. For real disks, follow the [native deployment guide](https://github.com/bontempa/hemofiles/blob/main/deploy/README.md): `--mounted` checks for three separate data devices and isolated state. Do not point the fixture profile at real disks or treat its three sample folders as production mounts. Deletion in a writable setup is permanent.

## Open the Docker dashboard without a socket

Hemodock generates a private administrator token on its own named volume:

```sh
docker compose up -d --wait hemodock
curl --noproxy '*' -fsS http://127.0.0.1:9121/health
docker compose --profile dock exec -T hemodock cat /state/token
```

Open <http://127.0.0.1:9121/> and sign in with the token. The dashboard is available, but Docker inventories and operations that need an engine are not. `--allow-actions`, `--allow-manage` and `--allow-shell` are not set.

### Opt in to inventory access on a disposable Docker host

The [socket override](../examples/compose.dock-socket.yaml) adds an operator-selected Unix socket and its numeric group. Use a socket writable by that group, and export its absolute path as `HEMODOCK_SOCKET` and numeric group ID as `HEMODOCK_SOCKET_GID`. You can read the group ID with `stat -c '%g' "$HEMODOCK_SOCKET"`. Then use the same two Compose files each time you start this variant:

```sh
docker compose -f compose.yaml -f examples/compose.dock-socket.yaml up -d --wait hemodock
```

**The Docker socket confers the daemon's authority, effectively root for a rootful daemon.** A read-only bind mount does not filter Docker API calls. Do not use this on a multi-user or sensitive host. The override does not enable Hemodock's web mutation switches, run a socket proxy, or share Compose project paths. For production stack editing, deployment, host cgroup telemetry or the host updater, use the [native Hemodock instructions](https://github.com/bontempa/hemodock#quick-start); a socket alone does not make those host resources available inside the container.

## Set up the search scheduler

```sh
install -d -m 0700 local
sudo install -d -m 0700 -o 10001 -g 10001 local/hemoscout

docker compose up -d --wait hemoscout
curl --noproxy '*' -fsS http://127.0.0.1:8877/health
```

Open <http://127.0.0.1:8877/> and choose a password of at least 10 characters immediately. The upstream image initializes its files in `/config`; it does not have any apps configured by this bundle. For a first connection, add an app reachable from the container and save it in **Preview only**. If joining a separately managed Docker network, use that app's service name and container port. `127.0.0.1` inside Scout refers to Scout's container. Keep the config/state directory across restarts and back it up privately. See [Hemoscout install and backup](https://github.com/bontempa/hemoscout/blob/main/docs/install.md) before configuring live searches or separate housekeeping rules.

## Put demo HTTPS in front of the monitor

Create a 30-day, self-signed certificate for `gate.test`. Keep the key private. This is for the curl demo only; do not install the certificate as a system trust anchor. The full-stack launcher generates the same certificate when it is missing.

```sh
install -d -m 0700 local
mkdir -m 0755 local/hemogate
(umask 077; openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
  -nodes -days 30 -subj /CN=gate.test -addext subjectAltName=DNS:gate.test \
  -keyout local/hemogate/key.pem -out local/hemogate/cert.pem)
chmod 0644 local/hemogate/cert.pem
sudo chown 10001:10001 local/hemogate/key.pem

docker compose up -d --wait hemovane hemogate
curl --noproxy '*' -fsS --cacert local/hemogate/cert.pem \
  --resolve gate.test:19443:127.0.0.1 https://gate.test:19443/healthz
```

The health response belongs to Hemovane and verifies the proxy path. Gate does not provide its own health page, certificate issuance, sign-in or shared sessions. It proxies one HTTP/1.1 upstream on the same host's loopback and preserves the HTTP Host, so the upstream must accept `gate.test`. If you change Hemovane's published port, set `HEMOGATE_UPSTREAM_PORT` to the same port. You can point Gate at another compatible local server without starting Hemovane. See [HemoGate's standalone and LAN documentation](https://github.com/bontempa/hemogate#standalone) for the TLS and request limits; the LAN interface mode is not part of Suite Compose.

## Run or stop all five

From the checkout or extracted configuration archive, run:

```sh
bash scripts/start-full.sh
```

The launcher checks Docker Engine 28+, the Compose plugin, `curl`, OpenSSL, the rootful/no-userns daemon requirement and the AMD64/ARM64 architecture. It copies `.env.example` to `.env` only when `.env` is missing, creates `local/` and the private `local/hemoscout` directory owned by `10001:10001` with mode `0700`, and creates `local/hemogate` plus a 30-day self-signed certificate for `gate.test` only when both certificate and key are absent. Existing certificate, key and state are validated but never overwritten. It calls `sudo` only to validate an existing private key that the caller cannot read, or when ownership or permissions under `local/` need changing. It then renders and checks `compose.yaml` for a socket, privileged mode or host PID namespace, runs `docker compose -f compose.yaml --profile full up -d --wait --wait-timeout 120`, and probes all five health endpoints. If an existing certificate is expired, mismatched or missing its key, remove `local/hemogate/cert.pem` and `local/hemogate/key.pem` and rerun.

`full` starts the same limited demos, not privileged integrations. It still mounts no host data disks and opens no Docker socket. To prepare the same prerequisites by hand, follow the Hemoscout and HemoGate sections above, then:

```sh
docker compose -f compose.yaml --profile full config --services
docker compose -f compose.yaml --profile full up -d --wait
docker compose -f compose.yaml --profile full ps
# When finished:
docker compose -f compose.yaml --profile full down
```

Plain `down` preserves the Files and Dock named volumes as well as the Scout state and Gate certificate in `local/`. Do not use `down --volumes` unless you mean to discard both named volumes, including their tokens. Keep `local/` private and out of Git. Back up Dock and Scout state separately before updating their images. If a profile fails to start, inspect `docker compose -f compose.yaml --profile full logs SERVICE` and check for a conflicting host port, a missing bind source, or incorrect ownership on private files. The launcher reads host-port overrides from the shell or `.env` for its probes; if you use a different port manually, use it in the corresponding probe URLs as well.
