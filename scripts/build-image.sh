#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
version=$(cat "$repo/os/buildroot/version.txt")
# Supply a separately downloaded and verified upstream Buildroot checkout.
br=$(realpath "${1:?Usage: bash scripts/build-image.sh BUILDROOT_SOURCE [configure|build]}")
mode=${2:-build}
[[ $mode == configure || $mode == build ]] || exit 2
[[ $(id -u) != 0 ]] || { echo 'Do not run as root' >&2; exit 1; }
[[ -f "$br/Makefile" && -f "$br/configs/raspberrypi3_64_defconfig" ]] || exit 1
# Verify checkout version from Buildroot Makefile; callers must verify source authenticity.
actual=$(sed -n 's/^export BR2_VERSION := //p; s/^BR2_VERSION := //p' "$br/Makefile" | head -n1)
[[ "$actual" == "$version" ]] || { echo "Expected Buildroot $version, found $actual" >&2; exit 1; }
out="$repo/out/rpi3-arm64"
mkdir -p "$out"
args=(-C "$br" "O=$out" "BR2_EXTERNAL=$repo/os/buildroot")
make "${args[@]}" raspberrypi3_64_defconfig
# Modify Kconfig assignments without depending on a kernel-specific config utility.
python3 - "$out/.config" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
settings = {
    "BR2_INSTALL_LIBSTDCPP": "y",
    "BR2_INIT_BUSYBOX": "y",
    "BR2_TOOLCHAIN_BUILDROOT_GLIBC": "y",
    "BR2_PACKAGE_DASHTSUMUGI": "y",
    "BR2_TARGET_GENERIC_HOSTNAME": '"dashtsumugi"',
    "BR2_SYSTEM_DHCP": '""',
    "BR2_TARGET_ENABLE_ROOT_LOGIN": "n",
}
lines = [line for line in p.read_text().splitlines()
         if not any(line.startswith(key + "=") or line == "# " + key + " is not set" for key in settings)]
lines.extend("# " + key + " is not set" if value == "n" else key + "=" + value for key, value in settings.items())
p.write_text("\n".join(lines) + "\n")
PY
make "${args[@]}" olddefconfig
for setting in BR2_PACKAGE_DASHTSUMUGI BR2_INIT_BUSYBOX BR2_aarch64; do
  grep -qx "$setting=y" "$out/.config"
done
[[ $mode == build ]] || exit 0
[[ -z $(git -C "$repo" status --porcelain) ]] || { echo "Commit tracked changes before building the image" >&2; exit 1; }
# Stage only the application inputs, outside the source-copy recursion.
stage="$out/app-source"
rm -rf -- "$stage"
mkdir -p "$stage"
# Copy committed files only, not untracked files or build output.
git -C "$repo" archive HEAD CMakeLists.txt LICENSE src | tar -xf - -C "$stage"
printf 'DASHTSUMUGI_OVERRIDE_SRCDIR = %s\n' "$stage" > "$out/local.mk"
make "${args[@]}" dashtsumugi-dirclean
make "${args[@]}"
make "${args[@]}" legal-info
# Preserve our own corresponding source separately (local packages may be omitted).
git -C "$repo" archive --format=tar.gz -o "$out/dashtsumugi-source.tar.gz" HEAD
# Keep the image local until firmware redistribution and corresponding-source review.
mkdir -p "$out/dist"
xz -T2 -c "$out/images/sdcard.img" > "$out/dist/DashTsumugi-rpi3-arm64-bench.img.xz"
(cd "$out/dist" && sha256sum DashTsumugi-rpi3-arm64-bench.img.xz > SHA256SUMS)
echo "Local bench image: $out/dist; legal material: $out/legal-info"
