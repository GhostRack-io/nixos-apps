# shellcheck shell=bash

set -euo pipefail
umask 0077

helper=$1
scratch=$(mktemp -d)
trap 'find "$scratch" -depth -delete' EXIT

prepare() {
  identity="$scratch/$1/identity"
  home="$scratch/$1/home"
  mkdir -p "$identity" "$home"
}

run_helper() {
  bash "$helper" "$identity" "$home"
}

expect_failure() {
  if run_helper; then
    printf 'Expected bootstrap to reject %s\n' "$1" >&2
    exit 1
  fi
}

prepare fresh
run_helper
[[ $(stat -c %a "$identity/radicle") == 600 ]]
[[ $(stat -c %a "$identity/radicle.pub") == 644 ]]
public=$(ssh-keygen -y -P '' -f "$identity/radicle")
[[ "$public" == ssh-ed25519\ * && "$public" == "$(<"$identity/radicle.pub")" ]]
private_hash=$(sha256sum "$identity/radicle")

mkdir "$home/storage"
run_helper
[[ $(sha256sum "$identity/radicle") == "$private_hash" ]]
[[ "$(<"$identity/radicle.pub")" == "$public" ]]

unlink "$identity/radicle.pub"
run_helper
[[ $(sha256sum "$identity/radicle") == "$private_hash" ]]
[[ "$(<"$identity/radicle.pub")" == "$public" ]]

ssh-keygen -q -t ed25519 -N '' -C '' -f "$scratch/other"
cp "$scratch/other.pub" "$identity/radicle.pub"
expect_failure 'a mismatched public key'
[[ $(sha256sum "$identity/radicle") == "$private_hash" ]]
cmp -s "$scratch/other.pub" "$identity/radicle.pub"

unlink "$identity/radicle"
expect_failure 'a missing private key'
[[ ! -e "$identity/radicle" ]]
cmp -s "$scratch/other.pub" "$identity/radicle.pub"

prepare prior-state
touch "$home/.existing"
expect_failure 'prior Radicle state'
[[ ! -e "$identity/radicle" && ! -e "$identity/radicle.pub" ]]
[[ -f "$home/.existing" ]]

prepare invalid
printf '%s\n' 'invalid private key' > "$identity/radicle"
expect_failure 'an invalid private key'
[[ "$(<"$identity/radicle")" == 'invalid private key' && ! -e "$identity/radicle.pub" ]]

prepare wrong-type
ssh-keygen -q -t ecdsa -N '' -C '' -f "$identity/radicle"
private_hash=$(sha256sum "$identity/radicle")
expect_failure 'a non-Ed25519 key'
[[ $(sha256sum "$identity/radicle") == "$private_hash" ]]
