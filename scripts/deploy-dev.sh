#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Fast development loop for the dev image: cross-compile the DashTsumugi app with
# the Buildroot toolchain and replace it on a running board over SSH. No SD card
# re-flash. Changes are lost if the board is re-flashed. Not an OTA mechanism for
# users; full-image A/B updates are planned (docs/adr/0003-ota-updates.md).
#
# Usage: bash scripts/deploy-dev.sh BOARD_IP_OR_HOSTNAME
#        bash scripts/deploy-dev.sh --rootfs BOARD_IP_OR_HOSTNAME
# --rootfs copies the whole root file system of the last dev image build
# (out/rpi3-arm64-dev/target) to the board and asks for a reboot: use it after
# adding packages or changing init scripts. It refuses if the boot partition
# (kernel, device trees, firmware config) changed; then re-flash instead.
# Both forms also set the board's clock from this PC: the board has no RTC and
# the dev image has no network time client.
# Requires a completed dev image build (DASHTSUMUGI_VARIANT=dev scripts/build-image.sh).
# DASHTSUMUGI_SSH selects the SSH client, e.g. Windows OpenSSH from WSL when WSL
# cannot reach the LAN:  DASHTSUMUGI_SSH=/mnt/c/Windows/System32/OpenSSH/ssh.exe
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
rootfs=0
if [[ ${1:-} == --rootfs ]]; then rootfs=1; shift; fi
host=${1:?Usage: bash scripts/deploy-dev.sh [--rootfs] BOARD_IP_OR_HOSTNAME}
out="$repo/out/rpi3-arm64-dev"
ssh_cmd=${DASHTSUMUGI_SSH:-ssh}
if [[ $rootfs == 1 ]]; then
  [[ -d $out/target && -f $out/images/Image ]] || { echo "No dev image build in $out" >&2; exit 1; }
  # Boot files the board must already have, as the new build produced them.
  # The kernel image embeds its build time, so compare its release instead.
  boot_sums=$(cd "$out/images" && sha256sum ./*.dtb | sed 's#  \./#  #'; cd "$out/images/rpi-firmware" && sha256sum config.txt cmdline.txt)
  krel=$(ls "$out/target/lib/modules")
  echo "Copying $(du -sh "$out/target" | cut -f1) root file system to $host (dev image $(sed -n 's/^dashtsumugi_commit=//p' "$out/legal-info/build-info.txt" | cut -c1-7))..."
  # Board-local state stays: SSH host keys, root's home, and runtime directories.
  # Buildroot's target/ is owned by the build user (the image gets root
  # ownership via fakeroot), so archive everything as root. The board's
  # BusyBox tar has no gzip support, so the stream is uncompressed.
  tar -C "$out/target" --exclude=./etc/dropbear --exclude=./root --exclude=./dev --exclude=./proc \
      --exclude=./sys --exclude=./run --exclude=./tmp --exclude=./var \
      --format=gnu --owner=0 --group=0 --numeric-owner -cf - . |
    "$ssh_cmd" -o ConnectTimeout=10 "root@$host" \
      "date -s @$(date +%s) >/dev/null; KREL=$krel NEED_KB=$(du -sk "$out/target" | cut -f1) BOOT_SUMS=\$(echo $(printf '%s\n' "$boot_sums" | base64 -w0) | base64 -d) sh -c \"\$(echo $(base64 -w0 < "$repo/scripts/rootfs-sync-remote.sh") | base64 -d)\""
  echo "Reboot the board to finish:  ssh root@$host reboot"
  exit 0
fi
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
# One connection, so a key passphrase is asked for only once. Stream the binary
# on stdin instead of scp: Dropbear has no SFTP server.
"$ssh_cmd" -o ConnectTimeout=10 "root@$host" "set -e
  date -s @$(date +%s) >/dev/null
  cat > /usr/bin/dashtsumugi.new
  echo '$sum  /usr/bin/dashtsumugi.new' | sha256sum -c >/dev/null 2>&1 || { echo 'Transfer corrupted; not installed' >&2; rm -f /usr/bin/dashtsumugi.new; exit 1; }
  chmod 0755 /usr/bin/dashtsumugi.new
  mv /usr/bin/dashtsumugi.new /usr/bin/dashtsumugi
  sync
  /usr/bin/dashtsumugi
  if [ -c /dev/fb0 ] && [ -c /dev/tty1 ]; then printf '\\033[2J\\033[H' > /dev/tty1; /usr/bin/dashtsumugi --splash /dev/fb0 /dev/tty1 || true; fi" < "$binary"
echo "Deployed $(git -C "$repo" describe --always --dirty) to $host"
