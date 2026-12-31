#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
compose() { docker compose --env-file .env.example -f compose.yaml "$@"; }
[[ $(compose config --services) == hemovane ]]
for profile in monitor files dock scout gate; do
  expected=hemo$profile
  if [[ $profile == monitor ]]; then expected=hemovane; fi
  [[ $(COMPOSE_PROFILES="$profile" compose config --services) == "$expected" ]]
done
compose --profile full config --format json | python3 -c '
import json, re, sys
services = json.load(sys.stdin)["services"]
with open("versions.json") as f:
    manifest = json.load(f)
pins = manifest["images"]
packages = {"hemodock":"hemodock", "hemofiles":"hemofiles", "hemogate":"hemogate-proxy", "hemoscout":"hemoscout", "hemovane":"hemovane"}
expected_binds = {
    "hemodock": {},
    "hemofiles": {"/state/demo": "examples/files"},
    "hemogate": {"/tls": "local/hemogate"},
    "hemoscout": {"/config": "local/hemoscout"},
    "hemovane": {"/etc/hemovane.conf": "examples/hemovane.conf"},
}
read_only_binds = {"/state/demo", "/etc/hemovane.conf", "/tls"}
expected_volumes = {
    "hemodock": {"/state": "hemodock-state"},
    "hemofiles": {"/state": "hemofiles-state"},
}
if set(manifest) != {"images", "version"}:
    sys.exit("versions.json must contain only images and version")
if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", str(manifest["version"])):
    sys.exit("Invalid suite version")
if set(services) != set(packages) or set(pins) != set(packages.values()):
    sys.exit("Expected one published image for each of the five services")
for app, package in packages.items():
    pin = pins[package]
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+@sha256:[a-f0-9]{64}", pin):
        sys.exit(f"Invalid release or digest: {app}")
    service = services[app]
    if "build" in service or service["image"] != f"ghcr.io/bontempa/{package}:{pin}":
        sys.exit(f"Compose and versions.json disagree: {app}")
    if any(port.get("host_ip") != "127.0.0.1" for port in service.get("ports", [])):
        sys.exit(f"Non-local port: {app}")
    if service.get("privileged") or service.get("devices") or service.get("pid") == "host":
        sys.exit(f"Unsafe service option: {app}")
    if "docker.sock" in json.dumps(service):
        sys.exit(f"Docker socket mount is not allowed by default: {app}")
    binds = {}
    volumes = {}
    for volume in service.get("volumes", []):
        if volume.get("type") == "bind":
            binds[volume["target"]] = volume
        elif volume.get("type") == "volume":
            volumes[volume["target"]] = volume["source"]
    expected = expected_binds[app]
    if set(binds) != set(expected):
        sys.exit(f"Unexpected bind mounts for {app}: {sorted(binds)}")
    for target, relative in expected.items():
        volume = binds[target]
        source = volume["source"]
        if not source.endswith("/" + relative):
            sys.exit(f"Unexpected bind source for {app} {target}: {source}")
        if target in read_only_binds and not volume.get("read_only"):
            sys.exit(f"Bind must be read-only: {app} {target}")
        if target not in read_only_binds and volume.get("read_only"):
            sys.exit(f"Expected writable private state bind: {app} {target}")
    if volumes != expected_volumes.get(app, {}):
        sys.exit(f"Unexpected volumes for {app}")
    print(app, pin)
'
