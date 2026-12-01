#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Install a signed A/B update bundle on a running dev board (ADR 0003).
# The bundle is written to the inactive slot by RAUC; the board keeps running
# the current slot until you reboot it. After the reboot, the new slot is used
# and kept only if the boot check passes (S99dashtsumugi marks it good);
# otherwise U-Boot falls back to the previous slot after 3 failed attempts.
#
# Usage: bash scripts/ota-push.sh BOARD_IP_OR_HOSTNAME [BUNDLE.raucb]
#   BUNDLE defaults to the newest bundle of the last dev image build.
# DASHTSUMUGI_SSH selects the SSH client, e.g. Windows OpenSSH from WSL:
#   DASHTSUMUGI_SSH=/mnt/c/Windows/System32/OpenSSH/ssh.exe
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
host=${1:?Usage: bash scripts/ota-push.sh BOARD_IP_OR_HOSTNAME [BUNDLE.raucb]}
bundle=${2:-$(ls -t "$repo"/out/rpi3-arm64-dev/dist/*.raucb 2>/dev/null | head -n 1)}
[[ -n $bundle && -s $bundle ]] || { echo "No bundle found; build the dev image first or pass a .raucb file" >&2; exit 1; }
ssh_cmd=${DASHTSUMUGI_SSH:-ssh}
sum=$(sha256sum "$bundle" | cut -d' ' -f1)
size_kb=$(( $(stat -c %s "$bundle") / 1024 + 1 ))
echo "Sending $(basename "$bundle") ($((size_kb / 1024)) MB) to $host..."
# Remote script sent base64-encoded: Windows ssh.exe command lines do not
# preserve shell quoting reliably.
remote=$(cat <<'REMOTE'
set -e
date -s "@$EPOCH" >/dev/null
grep -q ' /data ' /proc/mounts || { echo "/data is not mounted; is this an A/B image?" >&2; exit 2; }
command -v rauc >/dev/null || { echo "rauc not found; flash an A/B image first" >&2; exit 2; }
avail=$(df -k /data | awk 'NR == 2 { print $4 }')
[ "$avail" -gt "$NEED_KB" ] || { echo "Not enough space on /data: need $NEED_KB KB, $avail KB free" >&2; exit 4; }
mkdir -p /data/ota
rm -f /data/ota/update.raucb
cat > /data/ota/update.raucb
echo "$SUM  /data/ota/update.raucb" | sha256sum -c >/dev/null 2>&1 || { echo "Transfer corrupted; not installed" >&2; rm -f /data/ota/update.raucb; exit 1; }
echo "Installing into the inactive slot..."
rauc install /data/ota/update.raucb
rm -f /data/ota/update.raucb
rauc status
REMOTE
)
"$ssh_cmd" -o ConnectTimeout=10 "root@$host" \
  "EPOCH=$(date +%s) SUM=$sum NEED_KB=$size_kb sh -c \"\$(echo $(printf '%s' "$remote" | base64 -w0) | base64 -d)\"" < "$bundle"
echo
echo "Installed. Reboot the board to start the new slot:  ssh root@$host reboot"
