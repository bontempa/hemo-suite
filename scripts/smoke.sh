#!/usr/bin/env bash
# Exercise the actual image entrypoints with private disposable state.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(jq -er .version versions.json)
cid=''
clean() { if [[ -n $cid ]]; then docker rm -f "$cid" >/dev/null; cid=''; fi; }
trap clean EXIT
for app in hemodock hemofiles hemovane; do
  case $app in
    hemodock) endpoint=9121/health ;;
    hemofiles) endpoint=8765/healthz ;;
    hemovane) endpoint=61209/healthz ;;
  esac
  cid=$(docker run --pull never -d --network none --cap-drop ALL --security-opt no-new-privileges --memory 384m \
    --tmpfs /state:uid=10001,gid=10001,mode=0700,size=32m "ghcr.io/bontempa/hemo-suite/$app:$version")
  [[ $(docker inspect --format '{{.Config.User}}' "$cid") == 10001:10001 ]]
  docker exec "$cid" curl --retry 8 --retry-delay 1 --retry-connrefused --max-time 3 -fsS -o /dev/null "http://127.0.0.1:$endpoint"
  docker exec "$cid" curl -fsS --max-time 5 -o /dev/null "http://127.0.0.1:${endpoint%/*}/"
  if [[ $app != hemovane ]]; then docker exec "$cid" test -s /state/token; fi
  printf '%s ready\n' "$app"
  clean
done
