# SPDX-License-Identifier: GPL-3.0-only
# DashTsumugi U-Boot A/B boot script for RAUC (ADR 0003 phase 1).
# Uses the firmware-provided device tree at ${fdt_addr} (overlays already applied).

test -n "${BOOT_ORDER}" || setenv BOOT_ORDER "A B"
test -n "${BOOT_A_LEFT}" || setenv BOOT_A_LEFT 3
test -n "${BOOT_B_LEFT}" || setenv BOOT_B_LEFT 3

setenv bootargs
setenv rootpart
for BOOT_SLOT in "${BOOT_ORDER}"; do
	if test "x${bootargs}" != "x"; then
		# skip remaining slots
	elif test "x${BOOT_SLOT}" = "xA"; then
		if test 0x${BOOT_A_LEFT} -gt 0; then
			echo "DashTsumugi: slot A selected (${BOOT_A_LEFT} attempts remaining)"
			setexpr BOOT_A_LEFT ${BOOT_A_LEFT} - 1
			setenv rootpart 2
			setenv bootargs "root=/dev/mmcblk0p2 rootwait panic=10 console=tty1 console=ttyAMA0,115200 rauc.slot=A"
		fi
	elif test "x${BOOT_SLOT}" = "xB"; then
		if test 0x${BOOT_B_LEFT} -gt 0; then
			echo "DashTsumugi: slot B selected (${BOOT_B_LEFT} attempts remaining)"
			setexpr BOOT_B_LEFT ${BOOT_B_LEFT} - 1
			setenv rootpart 3
			setenv bootargs "root=/dev/mmcblk0p3 rootwait panic=10 console=tty1 console=ttyAMA0,115200 rauc.slot=B"
		fi
	fi
done

if test -n "${bootargs}"; then
	saveenv
else
	echo "DashTsumugi: no valid RAUC slot found, resetting tries"
	setenv BOOT_A_LEFT 3
	setenv BOOT_B_LEFT 3
	saveenv
	reset
fi

echo "DashTsumugi: loading /boot/Image from mmc 0:${rootpart}"
if ext4load mmc 0:${rootpart} ${kernel_addr_r} /boot/Image; then
	booti ${kernel_addr_r} - ${fdt_addr}
fi

echo "DashTsumugi: boot failed on mmc 0:${rootpart}, resetting"
reset
