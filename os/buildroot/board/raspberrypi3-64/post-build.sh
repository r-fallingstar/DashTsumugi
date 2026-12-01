#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Target post-build hook for Raspberry Pi 3 64-bit A/B images.
set -eu

# Add a console on tty1 (mirrors Buildroot's board/raspberrypi3-64/post-build.sh).
if [ -e "${TARGET_DIR}/etc/inittab" ]; then
	grep -qE '^tty1::' "${TARGET_DIR}/etc/inittab" || \
		sed -i '/GENERIC_SERIAL/a\
tty1::respawn:/sbin/getty -L  tty1 0 vt100 # HDMI console' "${TARGET_DIR}/etc/inittab"
fi

# Mount points for the FAT boot partition (uboot.env, dev config) and persistent data.
mkdir -p "${TARGET_DIR}/boot/firmware" "${TARGET_DIR}/data"

if [ -f "${TARGET_DIR}/etc/fstab" ]; then
	grep -q '[[:space:]]/boot/firmware[[:space:]]' "${TARGET_DIR}/etc/fstab" || \
		printf '/dev/mmcblk0p1\t/boot/firmware\tvfat\tdefaults,sync\t0\t0\n' >> "${TARGET_DIR}/etc/fstab"
	grep -q '[[:space:]]/data[[:space:]]' "${TARGET_DIR}/etc/fstab" || \
		printf '/dev/mmcblk0p4\t/data\t\text4\tdefaults,noatime\t0\t2\n' >> "${TARGET_DIR}/etc/fstab"
fi

# Install the RAUC public keyring certificate if provided by the build environment.
# Private keys are never copied into the image or committed to the repository.
if [ -n "${DASHTSUMUGI_RAUC_KEYRING:-}" ]; then
	if [ ! -f "${DASHTSUMUGI_RAUC_KEYRING}" ]; then
		echo "DASHTSUMUGI_RAUC_KEYRING not found: ${DASHTSUMUGI_RAUC_KEYRING}" >&2
		exit 1
	fi
	install -D -m 0644 "${DASHTSUMUGI_RAUC_KEYRING}" "${TARGET_DIR}/etc/rauc/keyring.pem"
fi
