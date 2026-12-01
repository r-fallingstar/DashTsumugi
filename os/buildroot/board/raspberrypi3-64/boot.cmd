# SPDX-License-Identifier: GPL-3.0-only
# DashTsumugi A/B boot script for U-Boot on the Raspberry Pi 3 (ADR 0003).
# Slot selection follows RAUC's U-Boot integration: BOOT_ORDER lists the slots
# to try and BOOT_<slot>_LEFT counts the remaining attempts. RAUC resets the
# count when the running system marks its slot good (S99dashtsumugi).
#   Slot A: /dev/mmcblk0p2 (mmc 0:2)    Slot B: /dev/mmcblk0p3 (mmc 0:3)
# The kernel is /boot/Image inside each slot, so kernel and userspace switch
# together. Device trees, overlays and the firmware stay on the boot partition.

# The firmware passes a device tree (overlays applied) at a dynamic address.
# U-Boot would reuse a saved fdt_addr instead, so keep it out of the saved
# environment.
setenv fw_fdt ${fdt_addr}
setenv fdt_addr

test -n "${BOOT_ORDER}" || setenv BOOT_ORDER "A B"
test -n "${BOOT_A_LEFT}" || setenv BOOT_A_LEFT 3
test -n "${BOOT_B_LEFT}" || setenv BOOT_B_LEFT 3

setenv rauc_slot
setenv root_part
for BOOT_SLOT in "${BOOT_ORDER}"; do
  if test -z "${rauc_slot}"; then
    if test "x${BOOT_SLOT}" = "xA"; then
      if test ${BOOT_A_LEFT} -gt 0; then
        setexpr BOOT_A_LEFT ${BOOT_A_LEFT} - 1
        setenv rauc_slot A
        setenv root_part 2
      fi
    elif test "x${BOOT_SLOT}" = "xB"; then
      if test ${BOOT_B_LEFT} -gt 0; then
        setexpr BOOT_B_LEFT ${BOOT_B_LEFT} - 1
        setenv rauc_slot B
        setenv root_part 3
      fi
    fi
  fi
done

if test -z "${rauc_slot}"; then
  echo "DashTsumugi: no slot has boot attempts left; resetting both to 3"
  setenv BOOT_A_LEFT 3
  setenv BOOT_B_LEFT 3
  setenv rauc_slot
  setenv root_part
  saveenv
  reset
fi
# Count this attempt before booting; only the BOOT_* variables matter.
saveenv
echo "DashTsumugi: booting slot ${rauc_slot} (attempts left: A ${BOOT_A_LEFT}, B ${BOOT_B_LEFT})"

# Keep the command line the firmware built from cmdline.txt: it adds the
# Ethernet MAC address, framebuffer size and more. Add the root file system.
fdt addr ${fw_fdt}
fdt get value fw_bootargs /chosen bootargs
setenv bootargs "${fw_bootargs} root=/dev/mmcblk0p${root_part} rootfstype=ext4 rauc.slot=${rauc_slot}"

if ext4load mmc 0:${root_part} ${kernel_addr_r} /boot/Image; then
  booti ${kernel_addr_r} - ${fw_fdt}
fi
# No kernel in the slot, or it failed to start: this attempt is already
# counted, so restart and let the next attempt or the other slot boot.
echo "DashTsumugi: slot ${rauc_slot} could not be started"
sleep 3
reset
