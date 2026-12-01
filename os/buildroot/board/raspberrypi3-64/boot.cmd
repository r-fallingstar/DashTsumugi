# SPDX-License-Identifier: GPL-3.0-only
# DashTsumugi U-Boot boot script (single-slot stage; A/B selection follows in ADR 0003 phase 1).
# Uses the firmware-provided device tree at ${fdt_addr} (overlays already applied).

setenv bootargs "root=/dev/mmcblk0p2 rootwait console=tty1 console=ttyAMA0,115200"

echo "DashTsumugi: loading /boot/Image from mmc 0:2"
if ext4load mmc 0:2 ${kernel_addr_r} /boot/Image; then
	booti ${kernel_addr_r} - ${fdt_addr}
else
	echo "DashTsumugi: failed to load /boot/Image from mmc 0:2"
fi
