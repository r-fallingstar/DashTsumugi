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
# Image variant: bench (default, no network or login) or dev (headless Wi-Fi/SSH access).
variant=${DASHTSUMUGI_VARIANT:-bench}
case $variant in
  bench) out="$repo/out/rpi3-arm64" ;;
  dev) out="$repo/out/rpi3-arm64-dev" ;;
  *) echo 'DASHTSUMUGI_VARIANT must be bench or dev' >&2; exit 2 ;;
esac
image="DashTsumugi-rpi3-arm64-$variant.img.xz"
mkdir -p "$out"
args=(-C "$br" "O=$out" "BR2_EXTERNAL=$repo/os/buildroot")
# Buildroot does not rebuild already-built packages when the configuration
# changes, so remember the previous configuration and start clean if it differs.
prev_config="$out/.config.previous"
[[ -f "$out/.config" ]] && cp "$out/.config" "$prev_config" || rm -f "$prev_config"
make "${args[@]}" raspberrypi3_64_defconfig
# Optional compiler cache (DASHTSUMUGI_CCACHE=1). Location: BR2_CCACHE_DIR, else Buildroot's default.
ccache=${DASHTSUMUGI_CCACHE:-0}
[[ $ccache == 0 || $ccache == 1 ]] || { echo 'DASHTSUMUGI_CCACHE must be 0 or 1' >&2; exit 2; }
# Modify Kconfig assignments without depending on a kernel-specific config utility.
python3 - "$out/.config" "$ccache" "$variant" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
ccache = sys.argv[2] == "1"
dev = sys.argv[3] == "dev"
settings = {
    "BR2_INSTALL_LIBSTDCPP": "y",
    "BR2_INIT_BUSYBOX": "y",
    "BR2_TOOLCHAIN_BUILDROOT_GLIBC": "y",
    "BR2_PACKAGE_DASHTSUMUGI": "y",
    "BR2_TARGET_GENERIC_HOSTNAME": '"dashtsumugi"',
    "BR2_TARGET_GENERIC_ISSUE": '"DashTsumugi pre-alpha DEVELOPMENT image (SSH enabled)"' if dev
                                else '"DashTsumugi pre-alpha bench image"',
    "BR2_PACKAGE_DASHTSUMUGI_DEV": "y" if dev else "n",
    "BR2_PACKAGE_DASHTSUMUGI_BENCH": "y" if dev else "n",
    "BR2_SYSTEM_DHCP": '""',
    "BR2_TARGET_ENABLE_ROOT_LOGIN": "n",
    "BR2_CCACHE": "y" if ccache else "n",
    # Boot via U-Boot; kernel Image lives in /boot/Image inside the rootfs
    # so A/B updates can atomically switch kernel and userspace together.
    "BR2_PACKAGE_RPI_FIRMWARE_CONFIG_FILE": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/config_3_64bit.txt"',
    "BR2_ROOTFS_POST_BUILD_SCRIPT": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/post-build.sh"',
    "BR2_ROOTFS_POST_IMAGE_SCRIPT": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/post-image.sh"',
    "BR2_LINUX_KERNEL_INSTALL_TARGET": "y",
    "BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/linux-rauc.fragment"',
    "BR2_TARGET_ROOTFS_EXT2_SIZE": '"256M"',
    "BR2_TARGET_UBOOT": "y",
    "BR2_TARGET_UBOOT_BUILD_SYSTEM_KCONFIG": "y",
    "BR2_TARGET_UBOOT_LATEST_VERSION": "y",
    "BR2_TARGET_UBOOT_BOARD_DEFCONFIG": '"rpi_3"',
    "BR2_TARGET_UBOOT_CONFIG_FRAGMENT_FILES": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/uboot.fragment"',
    "BR2_TARGET_UBOOT_FORMAT_BIN": "y",
    "BR2_TARGET_UBOOT_NEEDS_OPENSSL": "y",
    "BR2_TARGET_UBOOT_NEEDS_GNUTLS": "y",
    "BR2_TARGET_UBOOT_NEEDS_UTIL_LINUX": "y",
    "BR2_PACKAGE_HOST_UBOOT_TOOLS": "y",
    "BR2_PACKAGE_HOST_UBOOT_TOOLS_BOOT_SCRIPT": "y",
    "BR2_PACKAGE_HOST_UBOOT_TOOLS_BOOT_SCRIPT_SOURCE": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/boot.cmd"',
    "BR2_PACKAGE_HOST_UBOOT_TOOLS_ENVIMAGE": "y",
    # Empty source: U-Boot's complete default environment. A file with only the
    # A/B counters would replace the defaults (bootcmd, load addresses) when
    # U-Boot imports it. boot.scr adds BOOT_ORDER and the counters on first boot.
    "BR2_PACKAGE_HOST_UBOOT_TOOLS_ENVIMAGE_SOURCE": '""',
    # The firmware's command line without root=; boot.scr adds the slot's root.
    "BR2_PACKAGE_RPI_FIRMWARE_CMDLINE_FILE": '"$(BR2_EXTERNAL_DASHTSUMUGI_PATH)/board/raspberrypi3-64/cmdline.txt"',
    "BR2_PACKAGE_HOST_UBOOT_TOOLS_ENVIMAGE_SIZE": '"0x4000"',
    # RAUC A/B update controller (CLI standalone mode, no D-Bus required on BusyBox init).
    "BR2_PACKAGE_RAUC": "y",
    "BR2_PACKAGE_HOST_RAUC": "y",
    "BR2_PACKAGE_E2FSPROGS": "y",
}
if ccache:
    settings["BR2_CCACHE_INITIAL_SETUP"] = '"--max-size=3G"'
lines = [line for line in p.read_text().splitlines()
         if not any(line.startswith(key + "=") or line == "# " + key + " is not set" for key in settings)]
lines.extend("# " + key + " is not set" if value == "n" else key + "=" + value for key, value in settings.items())
p.write_text("\n".join(lines) + "\n")
PY
make "${args[@]}" olddefconfig
for setting in BR2_PACKAGE_DASHTSUMUGI BR2_INIT_BUSYBOX BR2_aarch64 BR2_LINUX_KERNEL_INSTALL_TARGET BR2_TARGET_UBOOT BR2_TARGET_UBOOT_FORMAT_BIN BR2_PACKAGE_HOST_UBOOT_TOOLS_BOOT_SCRIPT BR2_PACKAGE_HOST_UBOOT_TOOLS_ENVIMAGE BR2_PACKAGE_RAUC BR2_PACKAGE_HOST_RAUC BR2_PACKAGE_UBOOT_TOOLS_FWPRINTENV BR2_PACKAGE_E2FSPROGS; do
  grep -qx "$setting=y" "$out/.config" || { echo "$setting not enabled" >&2; exit 1; }
done
if [[ $variant == dev ]]; then
  for setting in BR2_PACKAGE_DASHTSUMUGI_DEV BR2_PACKAGE_DASHTSUMUGI_BENCH BR2_PACKAGE_FFMPEG BR2_PACKAGE_STRESS_NG BR2_PACKAGE_DROPBEAR BR2_PACKAGE_WPA_SUPPLICANT BR2_PACKAGE_BRCMFMAC_SDIO_FIRMWARE_RPI_WIFI; do
    grep -qx "$setting=y" "$out/.config" || { echo "$setting not enabled" >&2; exit 1; }
  done
else
  ! grep -qx 'BR2_PACKAGE_DASHTSUMUGI_DEV=y' "$out/.config"
fi
if [[ -f "$prev_config" ]] && ! cmp -s "$prev_config" "$out/.config"; then
  echo "Buildroot configuration changed since the last build of $out:"
  diff "$prev_config" "$out/.config" | grep '^[<>]' || true
  if [[ $mode == build ]]; then
    echo "Cleaning build products so every package is rebuilt (downloads and ccache are kept)."
    make "${args[@]}" clean
  fi
fi
rm -f "$prev_config"
[[ $mode == build ]] || exit 0
[[ -z $(git -C "$repo" status --porcelain) ]] || { echo "Commit tracked changes before building the image" >&2; exit 1; }
# RAUC signing pair for A/B update bundles (ADR 0003). It stays outside the
# repository; a development pair is created on first use. The certificate
# becomes the image's keyring, so a board only accepts bundles signed with the
# key of the build it was flashed with.
rauc_cert=${DASHTSUMUGI_RAUC_CERT:-$HOME/.dashtsumugi/keys/dev-ca.cert.pem}
rauc_key=${DASHTSUMUGI_RAUC_KEY:-$HOME/.dashtsumugi/keys/dev-ca.key.pem}
if [[ ! -e $rauc_cert && ! -e $rauc_key && -z ${DASHTSUMUGI_RAUC_CERT:-} ]]; then
  bash "$repo/scripts/ota-keygen.sh" "$(dirname -- "$rauc_cert")"
fi
[[ -s $rauc_cert && -s $rauc_key ]] || { echo "RAUC signing certificate/key missing: $rauc_cert, $rauc_key" >&2; exit 1; }
export DASHTSUMUGI_RAUC_KEYRING=${DASHTSUMUGI_RAUC_KEYRING:-$rauc_cert}
echo "Embedding RAUC keyring: $DASHTSUMUGI_RAUC_KEYRING"
# Stage only the application inputs, outside the source-copy recursion.
stage="$out/app-source"
rm -rf -- "$stage"
mkdir -p "$stage"
# Copy committed files only, not untracked files or build output.
git -C "$repo" archive HEAD CMakeLists.txt LICENSE src | tar -xf - -C "$stage"
printf 'DASHTSUMUGI_OVERRIDE_SRCDIR = %s\n' "$stage" > "$out/local.mk"
make "${args[@]}" dashtsumugi-dirclean
make "${args[@]}"
if [[ $ccache == 1 ]]; then
  make "${args[@]}" --no-print-directory ccache-stats | tee "$out/ccache-stats.txt"
fi
# Keep the legal-info output: hash-check warnings go to stderr, not legal-info/README.
make "${args[@]}" legal-info 2>&1 | tee "$out/legal-info.log"
legal="$out/legal-info"
# Preserve our own corresponding source separately (local packages may be omitted).
git -C "$repo" archive --format=tar.gz -o "$out/dashtsumugi-source.tar.gz" HEAD
# Buildroot's legal-info never saves Buildroot itself and always warns about it.
# Save the exact Buildroot tree used, excluding downloads and VCS metadata.
br_archive="$legal/buildroot-$version.tar.gz"
if br_rev=$(git -C "$br" rev-parse --verify HEAD 2>/dev/null) && [[ -z $(git -C "$br" status --porcelain --untracked-files=no) ]]; then
  git -C "$br" archive --format=tar.gz --prefix="buildroot-$version/" -o "$br_archive" HEAD
else
  br_rev=unknown
  tar -C "$(dirname -- "$br")" --exclude-vcs --exclude="$(basename -- "$br")/dl" --exclude="$(basename -- "$br")/output" \
    --sort=name --owner=0 --group=0 --numeric-owner -czf "$br_archive" "$(basename -- "$br")"
fi
# Machine-readable package/dependency list for SBOM and license review.
make "${args[@]}" --no-print-directory show-info > "$legal/show-info.json"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$legal/show-info.json"
# Collect legal-info warnings; only the mitigated Buildroot-source warning is expected.
sed -n 's/^WARNING: //p' "$out/legal-info.log" "$legal/README" | sort -u > "$legal/warnings.txt"
grep -vx 'the Buildroot source code has not been saved' "$legal/warnings.txt" > "$legal/unexpected-warnings.txt" || true
# Record how the image was produced.
{
  echo "dashtsumugi_commit=$(git -C "$repo" rev-parse HEAD)"
  echo "dashtsumugi_commit_date=$(git -C "$repo" show -s --format=%cI HEAD)"
  echo "variant=$variant"
  echo "buildroot_version=$version"
  echo "buildroot_revision=$br_rev"
  echo "buildroot_archive_sha256=$(sha256sum "$br_archive" | cut -d' ' -f1)"
  echo "defconfig=raspberrypi3_64_defconfig"
  echo "build_host=$(uname -srm)"
  echo "build_date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$legal/build-info.txt"
cp "$out/.config" "$legal/dashtsumugi.config"
(cd "$legal" && sha256sum "$(basename -- "$br_archive")" build-info.txt show-info.json dashtsumugi.config > SHA256SUMS.dashtsumugi)
# Keep the image local until firmware redistribution and corresponding-source review.
mkdir -p "$out/dist"
rm -f "$out"/dist/*.img.xz "$out"/dist/*.raucb "$out"/dist/*.raucb.sha256
xz -T2 -c "$out/images/sdcard.img" > "$out/dist/$image"
# Signed A/B update bundle with the same root file system (docs/ota.md).
bundle="DashTsumugi-rpi3-arm64-$variant-$(git -C "$repo" rev-parse --short=7 HEAD).raucb"
DASHTSUMUGI_VARIANT=$variant DASHTSUMUGI_RAUC_CERT=$rauc_cert DASHTSUMUGI_RAUC_KEY=$rauc_key \
  DASHTSUMUGI_OTA_VERSION=$(git -C "$repo" describe --always) \
  bash "$repo/scripts/build-bundle.sh" "$out/dist/$bundle"
rm -f "$out/dist/$bundle.sha256"
(cd "$out/dist" && sha256sum "$image" "$bundle" > SHA256SUMS)
echo "Local $variant image: $out/dist/$image"
echo "A/B update bundle: $out/dist/$bundle (install with scripts/ota-push.sh)"
echo "Legal material: $out/legal-info"
