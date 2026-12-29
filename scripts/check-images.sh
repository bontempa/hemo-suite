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
    pins = json.load(f)["images"]
packages = {"hemodock":"hemodock", "hemofiles":"hemofiles", "hemogate":"hemogate-proxy", "hemoscout":"hemoscout", "hemovane":"hemovane"}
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
    print(app, pin)
'
