# shellcheck shell=bash

set -euo pipefail
umask 0077

identity_dir=$1
radicle_home=$2
private_key="$identity_dir/radicle"
public_key="$private_key.pub"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

derive_public_key() {
  local derived key_type key_data
  derived=$(ssh-keygen -y -P '' -f "$1" </dev/null 2>/dev/null) ||
    fail 'Radicle identity must contain a valid, unencrypted OpenSSH private key.'
  read -r key_type key_data _ <<< "$derived"
  [[ "$key_type" == ssh-ed25519 && -n "$key_data" ]] ||
    fail 'Radicle identity must use an Ed25519 key.'
  printf '%s %s\n' "$key_type" "$key_data"
}

[[ ! -L "$private_key" && ! -L "$public_key" ]] ||
  fail 'Radicle identity files must be regular files.'

if [[ -e "$private_key" ]]; then
  [[ -f "$private_key" ]] || fail 'Radicle private key must be a regular file.'
  derived=$(derive_public_key "$private_key")
  if [[ -e "$public_key" ]]; then
    [[ -f "$public_key" && "$(<"$public_key")" == "$derived" ]] ||
      fail 'Radicle public key does not match the private key.'
    exit 0
  fi
else
  [[ ! -e "$public_key" ]] ||
    fail 'Radicle private key is missing. Restore it from backup.'

  shopt -s dotglob nullglob
  existing_state=("$radicle_home"/*)
  [[ ! -L "$radicle_home" && ( ! -e "$radicle_home" || -d "$radicle_home" ) &&
    "${#existing_state[@]}" -eq 0 ]] ||
    fail 'Radicle state already exists. Restore its identity before starting the node.'
fi

stage=$(mktemp -d "$identity_dir/.identity.XXXXXXXX")
cleanup() {
  [[ ! -e "$stage/radicle" ]] || unlink "$stage/radicle"
  [[ ! -e "$stage/radicle.pub" ]] || unlink "$stage/radicle.pub"
  rmdir "$stage"
}
trap cleanup EXIT

if [[ ! -e "$private_key" ]]; then
  ssh-keygen -q -t ed25519 -N '' -C '' -f "$stage/radicle" </dev/null
  derived=$(derive_public_key "$stage/radicle")
  mv -T "$stage/radicle" "$private_key"
fi
printf '%s\n' "$derived" > "$stage/radicle.pub"
chmod 0644 "$stage/radicle.pub"
mv -T "$stage/radicle.pub" "$public_key"
