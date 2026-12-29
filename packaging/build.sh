#!/usr/bin/env bash
set -euo pipefail
umask 022

fail() { printf 'build.sh: %s\n' "$*" >&2; exit 1; }
[[ $# == 3 ]] || fail 'usage: build.sh {hemodock|hemofiles|hemovane} /absolute/source /absolute/output'
app=$1
case $app in hemodock|hemofiles|hemovane) ;; *) fail "unknown app: $app" ;; esac
[[ $2 == /* && $3 == /* ]] || fail 'SOURCE_DIR and OUTPUT_DIR must be absolute'
[[ $(uname -s) == Linux ]] || fail 'build on native Linux'
case $(uname -m) in x86_64|aarch64) ;; *) fail 'expected x86_64 or aarch64' ;; esac

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
source_dir=$(realpath -e -- "$2") || fail 'SOURCE_DIR must exist'
[[ -d $source_dir && $(git -C "$source_dir" rev-parse --show-toplevel) == "$source_dir" ]] || fail 'SOURCE_DIR must be a Git checkout root'
[[ -z $(git -C "$source_dir" status --porcelain --untracked-files=all) ]] || fail 'SOURCE_DIR must be clean'
out=$(realpath -m -- "$3")
[[ ! -L ${3%/} && $out != / && $out != "$source_dir" && $out != "$source_dir/"* ]] || fail 'OUTPUT_DIR must not be a symlink or inside SOURCE_DIR'
if [[ -e $out ]]; then
    [[ -d $out && -z $(find "$out" -mindepth 1 -maxdepth 1 -printf x -quit) ]] || fail 'OUTPUT_DIR must be absent or empty'
fi

pin=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["source"][sys.argv[2]])' "$here/../versions.json" "$app")
revision=$(git -C "$source_dir" rev-parse HEAD)
[[ $pin =~ ^[0-9a-f]{40}$ && $revision == "$pin" ]] || fail "$app checkout is $revision, expected $pin"

# Match the public Ubuntu 24.04 CI toolchain. Nonstandard installs can set
# BLOOD_CC and place the companion unversioned ld.lld on PATH.
if [[ -d /usr/lib/llvm-18/bin ]]; then export PATH="/usr/lib/llvm-18/bin:$PATH"; fi
export BLOOD_CPU=generic
export BLOOD_CC=${BLOOD_CC:-$(command -v clang-18 || command -v clang || true)}
[[ -n $BLOOD_CC ]] && command -v "$BLOOD_CC" >/dev/null || fail 'install Clang 18 or set BLOOD_CC'
command -v ld.lld >/dev/null || fail 'install LLD 18 or put its ld.lld on PATH'
command -v blood >/dev/null || fail 'install Blood 0.0.25 and put it on PATH'
version=$(blood --version)
[[ $version =~ ^blood[[:space:]]+0\.0\.25([[:space:]]|$) ]] || fail "expected Blood 0.0.25; got $version"

mkdir -p -- "$(dirname -- "$out")"
context=''
work=$(mktemp -d)
cleanup() { rm -rf -- "$work"; if [[ -n $context ]]; then rm -rf -- "$context"; fi; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
context=$(mktemp -d -- "$(dirname -- "$out")/.${app}-context.XXXXXXXX")

# Export tracked files only. Builds and package fetching never edit the clone.
git -C "$source_dir" archive --format=tar "$revision" | tar -xf - -C "$work"
(
    cd -- "$work"
    blood pkg fetch
    cmp package.lock <(git -C "$source_dir" show "$revision:package.lock") || fail 'blood pkg fetch changed the pinned lockfile'
    if [[ $app == hemofiles ]]; then
        (cd hemocore && sha256sum -c SHA256SUMS)
        blood build --release -o ./hemofiles
    else
        blood build "$app.main" --release -o "./$app"
    fi
    [[ -s $app && -x $app ]] || fail "missing or nonexecutable build output: $app"
    install -m 0755 -- "$app" "$context/$app"
    install -m 0644 -- LICENSE "$context/LICENSE"
    if [[ $app == hemofiles ]]; then
        install -d -- "$context/web" "$context/hemocore"
        install -m 0644 -- web/* "$context/web/"
        install -m 0644 -- hemocore/*.css hemocore/*.js "$context/hemocore/"
        install -m 0644 -- THIRD_PARTY.md "$context/THIRD_PARTY.md"
    fi
)
if [[ -f $here/$app-entrypoint.sh ]]; then
    install -m 0755 -- "$here/$app-entrypoint.sh" "$context/entrypoint"
fi
printf '%s\n' "$revision" > "$context/SOURCE_REVISION"
chmod 0755 -- "$context"
# Rename from the same filesystem. A concurrently populated directory is not replaced.
mv -T -- "$context" "$out"
context=''
printf '%s context: %s\n' "$app" "$out"
