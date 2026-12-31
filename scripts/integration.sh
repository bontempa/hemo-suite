#!/usr/bin/env bash
# Use only on a disposable Linux runner with free demo ports.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$(pwd -P)
[[ ! -e local && ! -e .env ]]
export COMPOSE_PROJECT_NAME="hemo-test-$(openssl rand -hex 6)"
cp .env.example .env
# Scout creates state owned by uid 10001 with mode 0700 under the disposable checkout.
# Only fall back to passwordless sudo for that fixed directory when populated state blocks removal.
cleanup() {
  local status=$?
  trap - EXIT
  docker compose -f compose.yaml --profile full down -v --timeout 3 || true
  rm -f .env
  if [[ -e $repo/local ]]; then
    if [[ -L $repo/local || ! -d $repo/local ]]; then
      printf 'refusing to remove unexpected local path: %s\n' "$repo/local" >&2
      exit 1
    fi
    scout_dir=$repo/local/hemoscout
    if [[ -e $scout_dir ]]; then
      if [[ -L $scout_dir || ! -d $scout_dir ]]; then
        printf 'refusing to remove unexpected Scout path: %s\n' "$scout_dir" >&2
        exit 1
      fi
      rm -rf -- "$scout_dir" 2>/dev/null || sudo -n rm -rf -- "$scout_dir"
    fi
    if [[ -e $repo/local/hemogate ]]; then
      if [[ -L $repo/local/hemogate || ! -d $repo/local/hemogate ]]; then
        printf 'refusing to remove unexpected Gate path: %s\n' "$repo/local/hemogate" >&2
        exit 1
      fi
      rm -rf -- "$repo/local/hemogate"
    fi
    rmdir -- "$repo/local" 2>/dev/null || rm -rf -- "$repo/local"
  fi
  exit "$status"
}
trap cleanup EXIT
[[ $(docker compose -f compose.yaml config --services) == hemovane ]]
docker compose -f compose.yaml up -d --wait --wait-timeout 60
bash scripts/start-full.sh
for addr in 61209/healthz 9121/health 8765/healthz "${HEMOSCOUT_PORT:-8877}/health"; do
  curl --noproxy '*' -fsS --max-time 5 -o /dev/null "http://127.0.0.1:$addr"
  curl --noproxy '*' -fsS --max-time 5 -o /dev/null "http://127.0.0.1:${addr%/*}/"
  printf '%s ready\n' "$addr"
done
curl --noproxy '*' -fsS --max-time 5 --cacert local/hemogate/cert.pem \
  --resolve gate.test:19443:127.0.0.1 https://gate.test:19443/healthz
printf 'TLS proxy ready\n'
docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' $(docker compose -f compose.yaml --profile full ps -q)
