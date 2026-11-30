#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Fast development loop for the dev image: cross-compile the DashTsumugi app with
# the Buildroot toolchain and replace it on a running board over SSH. No SD card
# re-flash. Changes are lost if the board is re-flashed. Not an OTA mechanism for
# users; full-image A/B updates are planned (docs/adr/0003-ota-updates.md).
#
# Usage: bash scripts/deploy-dev.sh BOARD_IP_OR_HOSTNAME
# Requires a completed dev image build (DASHTSUMUGI_VARIANT=dev scripts/build-image.sh).
# DASHTSUMUGI_SSH selects the SSH client, e.g. Windows OpenSSH from WSL when WSL
# cannot reach the LAN:  DASHTSUMUGI_SSH=/mnt/c/Windows/System32/OpenSSH/ssh.exe
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
host=${1:?Usage: bash scripts/deploy-dev.sh BOARD_IP_OR_HOSTNAME}
out="$repo/out/rpi3-arm64-dev"
toolchain="$out/host/share/buildroot/toolchainfile.cmake"
[[ -f $toolchain ]] || { echo "No dev toolchain; build the dev image first: DASHTSUMUGI_VARIANT=dev bash scripts/build-image.sh BUILDROOT build" >&2; exit 1; }
for tool in cmake file; do
  command -v "$tool" >/dev/null || { echo "$tool not found; install it, e.g. sudo apt-get install -y cmake file" >&2; exit 1; }
done
build="$repo/build-arm64"
cmake -S "$repo" -B "$build" -DCMAKE_TOOLCHAIN_FILE="$toolchain" -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF > /dev/null
cmake --build "$build" -j "$(nproc)"
binary="$build/dashtsumugi"
file "$binary" | grep -q 'ARM aarch64' || { echo "Not an AArch64 binary: $binary" >&2; exit 1; }
sum=$(sha256sum "$binary" | cut -d' ' -f1)
ssh_cmd=${DASHTSUMUGI_SSH:-ssh}
# One connection, so a key passphrase is asked for only once. Stream the binary
# on stdin instead of scp: Dropbear has no SFTP server.
"$ssh_cmd" -o ConnectTimeout=10 "root@$host" "set -e
  cat > /usr/bin/dashtsumugi.new
  echo '$sum  /usr/bin/dashtsumugi.new' | sha256sum -c >/dev/null 2>&1 || { echo 'Transfer corrupted; not installed' >&2; rm -f /usr/bin/dashtsumugi.new; exit 1; }
  chmod 0755 /usr/bin/dashtsumugi.new
  mv /usr/bin/dashtsumugi.new /usr/bin/dashtsumugi
  sync
  /usr/bin/dashtsumugi
  if [ -c /dev/fb0 ] && [ -c /dev/tty1 ]; then printf '\\033[2J\\033[H' > /dev/tty1; /usr/bin/dashtsumugi --splash /dev/fb0 /dev/tty1 || true; fi" < "$binary"
echo "Deployed $(git -C "$repo" describe --always --dirty) to $host"
