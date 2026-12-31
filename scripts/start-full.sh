#!/usr/bin/env bash
# Prepare safe demo prerequisites and launch all five Hemo Suite services.
# This script never attaches a Docker socket or host data disks.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$(pwd -P)

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"; }

for tool in docker curl openssl install stat id; do need "$tool"; done
docker compose version >/dev/null 2>&1 || die "Docker Compose plugin is required"
[[ -f "$repo/compose.yaml" && -f "$repo/.env.example" ]] || die "run this script from a Hemo Suite configuration checkout"
[[ -d "$repo/examples/files" && -f "$repo/examples/hemovane.conf" ]] || die "the examples/ directory is incomplete"

server_version=$(docker version --format '{{.Server.Version}}' 2>/dev/null) || die "cannot reach the Docker daemon; start rootful Docker and retry"
major=${server_version%%.*}
if ! [[ $major =~ ^[0-9]+$ ]] || (( major < 28 )); then
  die "Docker Engine 28 or later is required (found ${server_version:-unknown})"
fi
security=$(docker info --format '{{json .SecurityOptions}}' 2>/dev/null) || die "cannot inspect the Docker daemon"
if [[ $security == *rootless* || $security == *userns* ]]; then
  die "rootful Docker without user-namespace remapping is required"
fi
arch=$(docker info --format '{{.Architecture}}' 2>/dev/null) || die "cannot read the Docker architecture"
case $arch in
  x86_64|amd64|aarch64|arm64) ;;
  *) die "only AMD64 and ARM64 are tested (found $arch)" ;;
esac

run_privileged() {
  if [[ $(id -u) -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    die "sudo is required to set ownership and permissions under local/"
  fi
}

cert_tmp=
cleanup() {
  if [[ -n $cert_tmp && -d $cert_tmp ]]; then
    rm -rf -- "$cert_tmp"
  fi
}
trap cleanup EXIT

if [[ -L "$repo/.env" ]]; then
  die "refusing symlink: .env"
fi
if [[ -e "$repo/.env" ]]; then
  [[ -f "$repo/.env" ]] || die ".env must be a regular file"
else
  install -m 0600 "$repo/.env.example" "$repo/.env"
fi

local_root=$repo/local
[[ ! -L $local_root ]] || die "refusing symlink: local"
if [[ -e $local_root ]]; then
  [[ -d $local_root ]] || die "local must be a directory"
  chmod 0700 "$local_root"
else
  (umask 077; mkdir -p "$local_root")
fi

gate_dir=$local_root/hemogate
[[ ! -L $gate_dir ]] || die "refusing symlink: local/hemogate"
if [[ ! -e $gate_dir ]]; then
  install -d -m 0755 "$gate_dir"
else
  [[ -d $gate_dir ]] || die "local/hemogate must be a directory"
  [[ $(stat -c '%a' "$gate_dir") == 755 ]] || chmod 0755 "$gate_dir"
fi

scout_dir=$local_root/hemoscout
[[ ! -L $scout_dir ]] || die "refusing symlink: local/hemoscout"
if [[ ! -e $scout_dir ]]; then
  run_privileged install -d -m 0700 -o 10001 -g 10001 "$scout_dir"
else
  [[ -d $scout_dir ]] || die "local/hemoscout must be a directory"
  [[ $(stat -c '%u:%g' "$scout_dir") == 10001:10001 ]] || run_privileged chown 10001:10001 "$scout_dir"
  [[ $(stat -c '%a' "$scout_dir") == 700 ]] || run_privileged chmod 0700 "$scout_dir"
fi

cert=$gate_dir/cert.pem
key=$gate_dir/key.pem
for path in "$cert" "$key"; do
  [[ ! -L $path ]] || die "refusing symlink: $path"
done

check_gate_regular() {
  local path=$1
  [[ ! -L $path ]] || die "refusing symlink: $path"
  [[ -f $path ]] || die "Gate certificate and key must be regular files: $path"
}

as_reader() {
  local path=$1
  shift
  if [[ -r $path ]]; then
    "$@"
  else
    check_gate_regular "$path"
    run_privileged "$@"
  fi
}

validate_gate_pair() {
  local cert_path=$1 key_path=$2 cert_pub key_pub cert_text
  check_gate_regular "$cert_path"
  check_gate_regular "$key_path"
  cert_pub=$(as_reader "$cert_path" openssl x509 -in "$cert_path" -noout -pubkey 2>/dev/null) \
    || die "local/hemogate/cert.pem is not a valid certificate"
  key_pub=$(as_reader "$key_path" openssl pkey -in "$key_path" -pubout 2>/dev/null) \
    || die "local/hemogate/key.pem is not a valid private key"
  [[ $cert_pub == "$key_pub" ]] || die "Gate certificate and key do not match; remove both to regenerate"
  as_reader "$cert_path" openssl x509 -in "$cert_path" -noout -checkend 0 >/dev/null 2>&1 \
    || die "Gate certificate has expired; remove local/hemogate/cert.pem and key.pem, then rerun"
  cert_text=$(as_reader "$cert_path" openssl x509 -in "$cert_path" -noout -text 2>/dev/null) \
    || die "cannot read the Gate certificate"
  grep -q 'DNS:gate.test' <<<"$cert_text" \
    || die "Gate certificate must include DNS:gate.test; remove both files to regenerate"
}

if [[ ! -e $cert && ! -e $key ]]; then
  cert_tmp=$(mktemp -d "$gate_dir/.cert.XXXXXX")
  (umask 077; openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
    -nodes -days 30 -subj /CN=gate.test -addext subjectAltName=DNS:gate.test \
    -keyout "$cert_tmp/key.pem" -out "$cert_tmp/cert.pem") >/dev/null 2>&1 \
    || die "failed to generate the demo certificate"
  chmod 0600 "$cert_tmp/key.pem"
  chmod 0644 "$cert_tmp/cert.pem"
  validate_gate_pair "$cert_tmp/cert.pem" "$cert_tmp/key.pem"
  run_privileged chown 10001:10001 "$cert_tmp/key.pem"
  mv "$cert_tmp/key.pem" "$key"
  mv "$cert_tmp/cert.pem" "$cert"
  rmdir "$cert_tmp"
  cert_tmp=
elif [[ -e $cert && -e $key ]]; then
  check_gate_regular "$cert"
  check_gate_regular "$key"
  existing_key_owner=$(stat -c '%u:%g' "$key")
  existing_key_mode=$(stat -c '%a' "$key")
  existing_cert_mode=$(stat -c '%a' "$cert")
  validate_gate_pair "$cert" "$key"
  [[ $existing_key_owner == 10001:10001 ]] || run_privileged chown 10001:10001 "$key"
  [[ $existing_key_mode == 600 ]] || run_privileged chmod 0600 "$key"
  [[ $existing_cert_mode == 644 ]] || chmod 0644 "$cert" 2>/dev/null || run_privileged chmod 0644 "$cert"
else
  die "local/hemogate must contain both cert.pem and key.pem; restore both or remove both to regenerate"
fi

[[ $(stat -c '%u:%g' "$key") == 10001:10001 ]] || die "failed to set Gate key ownership"
[[ $(stat -c '%a' "$key") == 600 ]] || die "failed to set Gate key mode"
[[ $(stat -c '%a' "$cert") == 644 ]] || die "failed to set Gate certificate mode"

env_value() {
  local key=$1 default=$2 value='' line
  if [[ -n ${!key:-} ]]; then
    value=${!key}
  elif [[ -f "$repo/.env" ]]; then
    line=$(grep -E "^[[:space:]]*${key}=" "$repo/.env" | tail -n 1 || true)
    if [[ -n $line ]]; then
      value=${line#*=}
      value=${value%%#*}
      value=${value#"${value%%[![:space:]]*}"}
      value=${value%"${value##*[![:space:]]}"}
      value=${value%\"}; value=${value#\"}
      value=${value%\'}; value=${value#\'}
      value=$(printf '%s' "$value" | tr -d '\r')
    fi
  fi
  [[ -n $value ]] || value=$default
  if ! [[ $value =~ ^[0-9]+$ ]] || (( 10#$value < 1 || 10#$value > 65535 )); then
    die "$key must be a TCP port number (found '$value')"
  fi
  printf '%s' "$value"
}

vane_port=$(env_value HEMOVANE_PORT 61209)
dock_port=$(env_value HEMODOCK_PORT 9121)
scout_port=$(env_value HEMOSCOUT_PORT 8877)
gate_port=$(env_value HEMOGATE_PORT 19443)
gate_upstream=$(env_value HEMOGATE_UPSTREAM_PORT 61209)
[[ $vane_port == "$gate_upstream" ]] \
  || die "HEMOVANE_PORT ($vane_port) must match HEMOGATE_UPSTREAM_PORT ($gate_upstream) for the full demo"

compose=(docker compose -f "$repo/compose.yaml" --profile full)
config_text=$("${compose[@]}" config) || die "invalid Compose configuration"
if grep -qE 'docker\.sock|privileged:[[:space:]]*true|pid:[[:space:]]*host' <<<"$config_text"; then
  die "refusing Compose configuration that requests a Docker socket, privileged mode or host PID namespace"
fi

"${compose[@]}" up -d --wait --wait-timeout 120

probe() {
  curl --noproxy '*' -fsS --retry 15 --retry-delay 1 --retry-connrefused --max-time 5 "$@" >/dev/null
}
probe "http://127.0.0.1:${vane_port}/healthz" || die "Hemovane health check failed; run: docker compose -f compose.yaml --profile full logs hemovane"
probe "http://127.0.0.1:${dock_port}/health" || die "Hemodock health check failed; run: docker compose -f compose.yaml --profile full logs hemodock"
probe "http://127.0.0.1:8765/healthz" || die "Hemofiles health check failed; run: docker compose -f compose.yaml --profile full logs hemofiles"
probe "http://127.0.0.1:${scout_port}/health" || die "Hemoscout health check failed; run: docker compose -f compose.yaml --profile full logs hemoscout"
probe --cacert "$cert" --resolve "gate.test:${gate_port}:127.0.0.1" "https://gate.test:${gate_port}/healthz" \
  || die "HemoGate health check failed; run: docker compose -f compose.yaml --profile full logs hemogate"

cat <<EOF
Hemo Suite full profile is ready:
  Hemovane  http://127.0.0.1:${vane_port}/
  Hemodock  http://127.0.0.1:${dock_port}/
  Hemofiles http://127.0.0.1:8765/
  Hemoscout http://127.0.0.1:${scout_port}/
  HemoGate  https://gate.test:${gate_port}/ (demo certificate: local/hemogate/cert.pem)

Files and Dock tokens stay on their named volumes:
  docker compose -f compose.yaml --profile full exec -T hemofiles cat /state/token
  docker compose -f compose.yaml --profile full exec -T hemodock cat /state/token
Stop with: docker compose -f compose.yaml --profile full down
No Docker socket or host data disks are attached.
EOF
