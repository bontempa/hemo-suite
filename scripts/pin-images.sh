#!/usr/bin/env bash
# Pin published app image tags and multi-platform digests in every suite file.
# Usage: bash scripts/pin-images.sh APP=VERSION@sha256:DIGEST [APP=... ...]
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'EOF'
Usage: bash scripts/pin-images.sh APP=VERSION@sha256:DIGEST [APP=... ...]

APP is one of: hemodock, hemofiles, hemogate, hemoscout, hemovane
(hemogate-proxy is also accepted for hemogate).

The script updates versions.json and compose.yaml together, runs
scripts/check-images.sh offline, and restores both files if validation fails.
Pass only tags and digests taken from the published app release.
EOF
}

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
  usage
  exit 0
fi
if [[ $# -eq 0 ]]; then
  usage >&2
  exit 2
fi
command -v python3 >/dev/null 2>&1 || { echo "error: python3 is required" >&2; exit 1; }
[[ -f versions.json && -f compose.yaml ]] || { echo "error: versions.json and compose.yaml are required" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -p versions.json "$tmp/versions.json.orig"
cp -p compose.yaml "$tmp/compose.yaml.orig"

python3 - "$@" <<'PY'
import json
import os
import re
import sys
from pathlib import Path

APPS = {
    "hemodock": ("hemodock", "HEMODOCK_IMAGE"),
    "hemofiles": ("hemofiles", "HEMOFILES_IMAGE"),
    "hemogate": ("hemogate-proxy", "HEMOGATE_IMAGE"),
    "hemogate-proxy": ("hemogate-proxy", "HEMOGATE_IMAGE"),
    "hemoscout": ("hemoscout", "HEMOSCOUT_IMAGE"),
    "hemovane": ("hemovane", "HEMOVANE_IMAGE"),
}
EXPECTED_PACKAGES = {"hemodock", "hemofiles", "hemogate-proxy", "hemoscout", "hemovane"}

def fail(message):
    print(f"error: {message}", file=sys.stderr)
    raise SystemExit(1)

updates = {}
for raw in sys.argv[1:]:
    if raw.count("=") != 1:
        fail(f"expected APP=VERSION@sha256:DIGEST, got: {raw}")
    app, pin = raw.split("=", 1)
    if app not in APPS:
        fail(f"unknown app: {app}")
    package, env_name = APPS[app]
    if package in updates:
        fail(f"duplicate pin for: {app}")
    match = re.fullmatch(r"([0-9]+\.[0-9]+\.[0-9]+)(@sha256:[a-f0-9]{64})", pin)
    if not match:
        fail(f"invalid tag or digest for {app}: {pin}")
    updates[package] = (env_name, pin)

versions_path = Path("versions.json")
compose_path = Path("compose.yaml")
try:
    manifest = json.loads(versions_path.read_text())
except json.JSONDecodeError as exc:
    fail(f"versions.json is not valid JSON: {exc}")
if set(manifest) != {"images", "version"} or not isinstance(manifest.get("images"), dict):
    fail("versions.json must contain only images and version")
pins = manifest["images"]
if set(pins) != EXPECTED_PACKAGES:
    fail("versions.json does not contain the expected five image packages")
if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", str(manifest.get("version", ""))):
    fail("versions.json has an invalid suite version")

compose_text = compose_path.read_text()
new_text = compose_text
summary = []
for package, (env_name, new_pin) in updates.items():
    old_pin = pins[package]
    if not isinstance(old_pin, str) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+@sha256:[a-f0-9]{64}", old_pin):
        fail(f"current versions.json pin is invalid for {package}")
    prefix = rf"(\s*image:\s*\$\{{{re.escape(env_name)}:-ghcr\.io/bontempa/{re.escape(package)}:)"
    suffix = r"(\}\s*)"
    pattern = re.compile(rf"(?m)^{prefix}{re.escape(old_pin)}{suffix}$")
    matches = pattern.findall(new_text)
    if len(matches) != 1:
        fail(f"compose.yaml must contain exactly one default {package} pin matching versions.json")
    new_text = pattern.sub(lambda m: m.group(1) + new_pin + m.group(2), new_text, count=1)
    pins[package] = new_pin
    summary.append((package, old_pin, new_pin))

new_manifest = json.dumps(manifest, indent=2) + "\n"
versions_tmp = versions_path.with_name(versions_path.name + ".tmp")
compose_tmp = compose_path.with_name(compose_path.name + ".tmp")
try:
    versions_tmp.write_text(new_manifest)
    compose_tmp.write_text(new_text)
    os.replace(versions_tmp, versions_path)
    os.replace(compose_tmp, compose_path)
finally:
    for path in (versions_tmp, compose_tmp):
        if path.exists():
            path.unlink()
for package, old_pin, new_pin in summary:
    print(f"{package}: {old_pin} -> {new_pin}")
PY

if ! bash scripts/check-images.sh; then
  cp -p "$tmp/versions.json.orig" versions.json
  cp -p "$tmp/compose.yaml.orig" compose.yaml
  echo "error: validation failed; restored previous pins" >&2
  exit 1
fi
echo "Pins updated in versions.json and compose.yaml and validated offline."
