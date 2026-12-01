#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Generate a local development signing key pair and self-signed certificate for
# RAUC OTA bundles. Never commit private keys to the repository.
#
# Usage: bash scripts/ota-keygen.sh [KEY_DIR]
# Default KEY_DIR: ~/.dashtsumugi/keys
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
dir=${1:-"$HOME/.dashtsumugi/keys"}
resolved=$(realpath -m "$dir")

case "$resolved" in
  "$repo"|"$repo"/*)
    echo "Refusing to store OTA private keys inside the repository: $resolved" >&2
    exit 1
    ;;
esac

command -v openssl >/dev/null || { echo "openssl not found" >&2; exit 1; }

cert="$resolved/dev-ca.cert.pem"
key="$resolved/dev-ca.key.pem"

if [[ -e "$cert" || -e "$key" ]]; then
  echo "Keys already exist in $resolved (remove them first to regenerate)." >&2
  exit 1
fi

mkdir -p "$resolved"
chmod 700 "$resolved"

openssl req -x509 -newkey rsa:4096 -nodes \
  -keyout "$key" \
  -out "$cert" \
  -days 3650 \
  -subj "/O=DashTsumugi/CN=DashTsumugi Dev OTA" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,digitalSignature,keyCertSign" \
  2>/dev/null

chmod 600 "$key"
chmod 644 "$cert"

echo "Generated development OTA signing key pair:"
echo "  Certificate (keyring): $cert"
echo "  Private key (keep secret): $key"
