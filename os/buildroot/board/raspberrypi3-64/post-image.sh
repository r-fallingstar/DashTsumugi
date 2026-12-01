#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Build the Raspberry Pi 3 64-bit A/B SD card image including U-Boot, boot.scr
# and the initial uboot.env.
set -e

BOARD_DIR="$(dirname "$0")"
GENIMAGE_CFG="${BINARIES_DIR}/genimage.cfg"
GENIMAGE_TMP="${BUILD_DIR}/genimage.tmp"

FILES=()
for i in "${BINARIES_DIR}"/*.dtb "${BINARIES_DIR}"/rpi-firmware/*; do
	[ -e "$i" ] || continue
	FILES+=( "${i#${BINARIES_DIR}/}" )
done

KERNEL=$(sed -n 's/^kernel=//p' "${BINARIES_DIR}/rpi-firmware/config.txt")
[ -n "$KERNEL" ] || { echo "No kernel= line in config.txt" >&2; exit 1; }
FILES+=( "${KERNEL}" )

if [ -f "${BINARIES_DIR}/boot.scr" ]; then
	FILES+=( "boot.scr" )
fi

if [ -f "${BINARIES_DIR}/uboot-env.bin" ]; then
	cp "${BINARIES_DIR}/uboot-env.bin" "${BINARIES_DIR}/uboot.env"
	FILES+=( "uboot.env" )
fi

BOOT_FILES=$(printf '\\t\\t\\t"%s",\\n' "${FILES[@]}")
sed "s|#BOOT_FILES#|${BOOT_FILES}|" "${BOARD_DIR}/genimage.cfg.in" \
	> "${GENIMAGE_CFG}"

trap 'rm -rf "${ROOTPATH_TMP}"' EXIT
ROOTPATH_TMP="$(mktemp -d)"

rm -rf "${GENIMAGE_TMP}"

genimage \
	--rootpath "${ROOTPATH_TMP}" \
	--tmppath "${GENIMAGE_TMP}" \
	--inputpath "${BINARIES_DIR}" \
	--outputpath "${BINARIES_DIR}" \
	--config "${GENIMAGE_CFG}"
