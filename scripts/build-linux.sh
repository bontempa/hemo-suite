#!/usr/bin/env bash
# Run on a native Linux builder with Blood 0.0.25 and clang installed.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
arch=$(dpkg --print-architecture)
case "$arch" in amd64|arm64) ;; *) exit 2;; esac
version=$(jq -er .version versions.json)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p dist
for app in hemodock hemofiles hemovane; do
  rev=$(jq -er --arg app "$app" '.source[$app]' versions.json)
  [[ $rev =~ ^[a-f0-9]{40}$ ]]
  src=$work/$app
  git init -q "$src"
  git -C "$src" fetch -q --depth=1 "https://github.com/bontempa/$app.git" "$rev"
  git -C "$src" checkout -q --detach FETCH_HEAD
  [[ $(git -C "$src" rev-parse HEAD) == "$rev" ]]
  if [[ $app == hemodock && ${INSTALL_BLOOD:-0} == 1 ]]; then
    pushd "$src"
    source .github/scripts/blood.sh
    arch=$(dpkg --print-architecture)
    version=$(jq -er .version "$root/versions.json")
    popd
  fi
  out=$work/output/$app
  bash packaging/build.sh "$app" "$src" "$out"
  tar -C "$work/output" -czf "dist/$app-linux-$arch.tar.gz" "$app"
  image="ghcr.io/bontempa/hemo-suite/$app:$version"
  docker build --label org.opencontainers.image.source=https://github.com/bontempa/hemo-suite \
    --label "org.opencontainers.image.revision=$(git rev-parse HEAD)" --label "org.opencontainers.image.version=$version" \
    -t "$image" -f "packaging/$app.Dockerfile" "$out"
  [[ $(docker image inspect --format '{{.Architecture}}' "$image") == "$arch" ]]
done
