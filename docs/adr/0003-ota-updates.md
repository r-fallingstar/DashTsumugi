# ADR 0003: Over-the-air updates

Accepted, 2026-12-01. Phase 0 is implemented. Phase 1 (A/B with RAUC and U-Boot) is implemented for development builds; see [A/B updates](../ota.md). Phases 2 and 3 are partly prepared: bundles are signed, and a data partition exists.

A head unit in a car is rarely next to a keyboard or SD card reader, so updates must arrive over the network and must never leave the unit unbootable.

## Phases

0. **Developer deploy (implemented).** The `dev` image variant joins Wi-Fi or Ethernet and runs a key-only SSH server. `scripts/deploy-dev.sh` cross-compiles the app with the Buildroot toolchain and replaces `/usr/bin/dashtsumugi` over SSH. `--rootfs` also replaces the root file system files of the running board, but not the kernel or boot files. Neither form has rollback, and neither is for users.
1. **A/B full-image updates with rollback (implemented, development key).** There are two root file system slots. An update is installed into the inactive slot and the bootloader tries it once. The new slot is marked good only after the system confirms health, for example when the DashTsumugi service starts and the display works. Otherwise the board falls back to the previous slot. Candidates:
   - **RAUC with U-Boot** boot counting on the Pi 3. RAUC is in Buildroot, uses signed bundles and has a hawkBit client.
   - **SWUpdate** is the alternative.
   - The Pi firmware's `tryboot` A/B mechanism is documented for Pi 4/5 and is not assumed to be available on the Pi 3.
2. **Signed bundles and a delivery channel.** Bundles are signed with an offline key, and the device keeps only the public key. Delivery starts with pull from a local server or USB, with optional hawkBit later. There is no automatic update while driving: install only when parked, and reboot only on user confirmation or at the next ignition cycle.
3. **Data persistence.** A separate data partition keeps settings and pairing data across slot switches. Its schema migrations must support rollback.

## Consequences

- The partition layout changes: boot, rootfs A, rootfs B and data. Existing bench SD cards must be re-flashed once when phase 1 lands.
- Read-only root file systems become the default, which also removes the ext4 journal-replay delay seen after power cuts.
- Update bundles are a form of distribution. The firmware redistribution and corresponding-source review (os-build.md distribution gate) must pass before bundles are published anywhere.

## Phase 1 implementation notes

- U-Boot 2025.01 (`rpi_3`) is started by the Pi firmware. `boot.scr` follows RAUC's U-Boot conventions (`BOOT_ORDER`, `BOOT_A_LEFT`, `BOOT_B_LEFT`; 3 attempts). It keeps the firmware-built command line, so the Ethernet MAC address and framebuffer settings survive. It clears `fdt_addr` before saving the environment, because U-Boot would otherwise reuse a stale firmware DTB address.
- The kernel lives in each slot (`/boot/Image`). Device trees, overlays, firmware, U-Boot and `config.txt` stay on the shared boot partition and are not updated by RAUC.
- RAUC 1.13 without D-Bus. Bundles use the verity format: the kernel config fragment enables dm-verity, loop and squashfs. RAUC keeps its status in `/data/rauc.status`, and `fw_setenv` edits `/boot/firmware/uboot.env`. `/boot/firmware` and `/data` are mounted from `/etc/fstab`.
- Health check: `S99dashtsumugi` marks the slot good when its smoke check passes and bad when it fails. A richer check (display up, projection service running) should replace it as those components appear.
- Not yet: read-only root file system, redundant U-Boot environment, an update channel other than SSH push, and the parked-only install rule (needs the ESP32 vehicle interface, [hardware notes](../hardware.md)).
