#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Build a signed RAUC update bundle (.raucb) from a completed Buildroot image build.
#
# Usage: bash scripts/build-bundle.sh [--broken-smoke] [OUTPUT_BUNDLE]
#   --broken-smoke  replace /usr/bin/dashtsumugi in a temporary copy of rootfs.ext4
#                   with a stub that exits 1, to verify automatic A/B rollback.
# Environment:
#   DASHTSUMUGI_VARIANT    bench (default) or dev
#   DASHTSUMUGI_RAUC_CERT  path to signing cert (default: ~/.dashtsumugi/keys/dev-ca.cert.pem)
#   DASHTSUMUGI_RAUC_KEY   path to signing key  (default: ~/.dashtsumugi/keys/dev-ca.key.pem)
#   DASHTSUMUGI_OTA_VERSION  version string embedded in manifest (default: git describe + UTC timestamp)
set -euo pipefail

broken_smoke=0
if [[ ${1:-} == --broken-smoke ]]; then
  broken_smoke=1
  shift
fi

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
variant=${DASHTSUMUGI_VARIANT:-bench}
case $variant in
  bench) out="$repo/out/rpi3-arm64" ;;
  dev) out="$repo/out/rpi3-arm64-dev" ;;
  *) echo 'DASHTSUMUGI_VARIANT must be bench or dev' >&2; exit 2 ;;
esac

rauc="$out/host/bin/rauc"
rootfs="$out/images/rootfs.ext4"
[[ -x "$rauc" ]] || { echo "host-rauc not found at $rauc; run scripts/build-image.sh first" >&2; exit 1; }
[[ -s "$rootfs" ]] || { echo "rootfs.ext4 not found at $rootfs; run scripts/build-image.sh first" >&2; exit 1; }

cert=${DASHTSUMUGI_RAUC_CERT:-"$HOME/.dashtsumugi/keys/dev-ca.cert.pem"}
key=${DASHTSUMUGI_RAUC_KEY:-"$HOME/.dashtsumugi/keys/dev-ca.key.pem"}
[[ -f "$cert" ]] || { echo "Signing certificate not found: $cert (run bash scripts/ota-keygen.sh)" >&2; exit 1; }
[[ -f "$key" ]] || { echo "Signing key not found: $key (run bash scripts/ota-keygen.sh)" >&2; exit 1; }

suffix=""
[[ $broken_smoke == 1 ]] && suffix="-broken-smoke"
version=${DASHTSUMUGI_OTA_VERSION:-"$(git -C "$repo" describe --always --dirty 2>/dev/null || echo dev)-$(date -u +%Y%m%dT%H%M%SZ)${suffix}"}
bundle=${1:-"$out/dist/DashTsumugi-rpi3-arm64-$variant-$version.raucb"}

mkdir -p "$(dirname -- "$bundle")"
rm -f "$bundle"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

cp "$rootfs" "$stage/rootfs.ext4"
if [[ $broken_smoke == 1 ]]; then
  debugfs_bin="$out/host/sbin/debugfs"
  [[ -x "$debugfs_bin" ]] || debugfs_bin=$(command -v debugfs || echo /usr/sbin/debugfs)
  [[ -x "$debugfs_bin" ]] || { echo "debugfs not found; install e2fsprogs" >&2; exit 1; }
  cat > "$stage/broken-dashtsumugi" <<'STUB'
#!/bin/sh
echo "DashTsumugi rollback test: intentional smoke check failure"
exit 1
STUB
  chmod 0755 "$stage/broken-dashtsumugi"
  cat > "$stage/debugfs.cmds" <<CMDS
rm usr/bin/dashtsumugi
write $stage/broken-dashtsumugi usr/bin/dashtsumugi
set_inode_field usr/bin/dashtsumugi mode 0100755
CMDS
  "$debugfs_bin" -w -f "$stage/debugfs.cmds" "$stage/rootfs.ext4"
  rm -f "$stage/broken-dashtsumugi" "$stage/debugfs.cmds"
fi

cat > "$stage/manifest.raucm" <<EOF
[update]
compatible=dashtsumugi-rpi3
version=$version

[bundle]
format=verity

[image.rootfs]
filename=rootfs.ext4
EOF

"$rauc" bundle \
  --cert="$cert" \
  --key="$key" \
  "$stage" \
  "$bundle"

"$rauc" info --keyring="$cert" "$bundle" > /dev/null
sha256sum "$bundle" > "${bundle}.sha256"
echo "Created signed RAUC bundle: $bundle"
