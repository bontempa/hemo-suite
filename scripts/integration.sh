#!/usr/bin/env bash
# Use only on a disposable Linux runner with free demo ports.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ! -e local && ! -e .env ]]
export COMPOSE_PROJECT_NAME="hemo-test-$(openssl rand -hex 6)"
cp .env.example .env
trap 'docker compose --profile full down -v --timeout 3; rm -f .env' EXIT
install -d -m 0700 local
mkdir -m 755 local/hemogate local/hemoscout
(umask 077; openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
  -nodes -days 1 -subj /CN=gate.test -addext subjectAltName=DNS:gate.test \
  -keyout local/hemogate/key.pem -out local/hemogate/cert.pem)
chmod 0644 local/hemogate/cert.pem
sudo chown 10001:10001 local/hemogate/key.pem local/hemoscout
[[ $(docker compose config --services) == hemovane ]]
docker compose up -d --wait --wait-timeout 60
docker compose --profile full up -d --wait --wait-timeout 90
for addr in 61209/healthz 9121/health 8765/healthz "${HEMOSCOUT_PORT:-8877}/health"; do
  curl --noproxy '*' -fsS --max-time 5 -o /dev/null "http://127.0.0.1:$addr"
  curl --noproxy '*' -fsS --max-time 5 -o /dev/null "http://127.0.0.1:${addr%/*}/"
  printf '%s ready\n' "$addr"
done
curl --noproxy '*' -fsS --max-time 5 --cacert local/hemogate/cert.pem \
  --resolve gate.test:19443:127.0.0.1 https://gate.test:19443/healthz
printf 'TLS proxy ready\n'
docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' $(docker compose --profile full ps -q)
