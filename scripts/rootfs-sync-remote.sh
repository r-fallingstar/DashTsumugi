# SPDX-License-Identifier: GPL-3.0-only
# Runs ON THE BOARD via scripts/deploy-dev.sh --rootfs; reads a tar of the
# new root file system on stdin. Development images only, no rollback.
# Sent base64-encoded so no shell quoting survives a Windows ssh.exe command line.
# Expects KREL (kernel release of the new build), BOOT_SUMS (sha256sum lines for
# device trees and firmware config, relative to the boot partition), NEED_KB and
# R (root prefix, empty on the board; set for tests).
set -e
R=${R:-}
stage="$R/root/rootfs-new"
boot="$R/boot/firmware"
# 1. The boot partition (kernel, device trees, firmware config) is not updated
#    here; refuse if the new build changed it.
if [ -z "${SKIP_BOOT_CHECK:-}" ]; then
  if [ -n "${KREL:-}" ] && [ "$(uname -r)" != "$KREL" ]; then
    echo "Kernel $(uname -r) on the board, $KREL in the new build: re-flash the SD card instead." >&2
    exit 3
  fi
  mkdir -p "$boot"
  mounted_here=0
  if ! grep -q " $boot " /proc/mounts 2>/dev/null; then
    mount -t vfat -o ro /dev/mmcblk0p1 "$boot" && mounted_here=1
  fi
  if ! (cd "$boot" && echo "$BOOT_SUMS" | sha256sum -c >/dev/null 2>&1); then
    (cd "$boot" && echo "$BOOT_SUMS" | sha256sum -c 2>&1 | grep -v ': OK$') >&2 || true
    [ $mounted_here = 0 ] || umount "$boot" 2>/dev/null || true
    echo "Boot partition differs from the new build: re-flash the SD card instead." >&2
    exit 3
  fi
  [ $mounted_here = 0 ] || umount "$boot" 2>/dev/null || true
fi
# 2. The staging copy needs room next to the current files. Remove a staging
#    directory left by an interrupted run first.
rm -rf "$stage"
if [ -n "${NEED_KB:-}" ]; then
  avail=$(df -k "$R/" | awk 'NR == 2 { print $4 }')
  if [ "$avail" -lt "$NEED_KB" ]; then
    echo "Not enough space: need ${NEED_KB} KB, ${avail} KB free. Re-flash instead." >&2
    exit 4
  fi
fi
# 3. Unpack into a staging directory on the same file system.
rm -rf "$stage"
mkdir -p "$stage"
tar -xf - -C "$stage"
# 4. Move entries into place. rename() replaces files atomically, so running
#    programs keep their old copy until they restart.
cd "$stage"
find . -type d | while IFS= read -r d; do mkdir -p "$R/${d#./}"; done
skipped=0
find . ! -type d | while IFS= read -r f; do
  dst="$R/${f#./}"
  if [ -d "$dst" ] && [ ! -L "$dst" ]; then
    echo "skipped (directory on board): /${f#./}" >&2
    continue
  fi
  mv -f "$f" "$dst"
done
cd /
rm -rf "$stage"
# Permissions Buildroot applies through its device table when it makes the image.
chmod 4755 "$R/bin/busybox" 2>/dev/null || true
sync
echo "Root file system updated; reboot to restart all services."
