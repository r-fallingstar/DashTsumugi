# A/B updates / OTA 更新（A/B 方式）

DashTsumugi images use two root file system slots, so an update can be installed while the system runs and is only kept if the new system boots and passes its check ([ADR 0003](adr/0003-ota-updates.md), phase 1). This is a development workflow: bundles are signed with a development key and must not be published ([distribution gate](os-build.md#distribution-gate)).

## How it works / 仕組み

| Partition | Contents |
| --- | --- |
| p1 `boot` (FAT, 32 MB, `/boot/firmware`) | Pi firmware, device trees, U-Boot, `boot.scr`, `uboot.env` (A/B counters), `cmdline.txt`, dev settings files |
| p2 rootfs **A** (ext4, 256 MB) | System, including its own kernel `/boot/Image` |
| p3 rootfs **B** (ext4, 256 MB) | Same image as A after flashing; updates go to whichever slot is not running |
| p4 `data` (ext4, 512 MB, `/data`) | SSH host keys, RAUC status, bench reports, uploaded bundles |

1. The firmware starts U-Boot, and `boot.scr` picks the first slot in `BOOT_ORDER` that has attempts left (`BOOT_A_LEFT` / `BOOT_B_LEFT`, 3 each). It counts the attempt down before booting that slot's kernel.
2. When `S99dashtsumugi` passes its boot check, it runs `rauc status mark-good`, which resets the slot's attempts. A failed check runs `mark-bad`.
3. `rauc install` writes a signed bundle into the inactive slot and puts that slot first in `BOOT_ORDER`. If the new slot fails to boot or fails its check three times, U-Boot falls back to the other slot.

Not covered by A/B: the boot partition (firmware, device trees, overlays, U-Boot, `config.txt`, `cmdline.txt`). Changes there still need a re-flash.

The HDMI console shows `DashTsumugi: slot A marked good` (or `B`) after each successful boot; U-Boot prints which slot it boots and the attempts left.

## Keys / 署名鍵

`scripts/build-image.sh` signs bundles with `~/.dashtsumugi/keys/dev-ca.key.pem` and installs the matching certificate `dev-ca.cert.pem` as the image's keyring (`/etc/rauc/keyring.pem`). If neither file exists, the first build creates the pair with `scripts/ota-keygen.sh`, which refuses to write inside the repository. Back up the two files together; never commit them.

- A board accepts only bundles signed with the key of the build it was flashed with. If you lose or replace the key, re-flash once.
- To use another pair, set `DASHTSUMUGI_RAUC_CERT` and `DASHTSUMUGI_RAUC_KEY`. `scripts/build-bundle.sh` can also sign a bundle from an existing build.

## First flash / 最初の書き込み

The A/B layout changes the partition table, so existing SD cards must be re-flashed once. Then, every build produces both files in `out/rpi3-arm64-dev/dist/`:

- `DashTsumugi-rpi3-arm64-dev.img.xz`: full SD card image (flash once)
- `DashTsumugi-rpi3-arm64-dev-<commit>.raucb`: signed update bundle

Flash the `.img.xz` as before and copy `dashtsumugi-dev.txt` and `dashtsumugi-authorized_keys` to the boot drive again. SSH host keys are now kept on `/data`, so the host-key warning appears only after a re-flash, not after updates.

## Install an update / 更新の手順

On the build PC (WSL), after changing code or the OS configuration:

```sh
DASHTSUMUGI_VARIANT=dev DASHTSUMUGI_CCACHE=1 bash scripts/build-image.sh ~/buildroot build
```

Send and install the newest bundle (Windows OpenSSH from WSL, see [development image](dev-image.md)):

```sh
DASHTSUMUGI_SSH=/mnt/c/Windows/System32/OpenSSH/ssh.exe bash scripts/ota-push.sh 192.168.1.180
```

`rauc status` at the end shows the new slot as the next boot target. Reboot when convenient:

```sh
/mnt/c/Windows/System32/OpenSSH/ssh.exe root@192.168.1.180 reboot
```

Check the result after the reboot:

```sh
/mnt/c/Windows/System32/OpenSSH/ssh.exe root@192.168.1.180 "rauc status; cat /proc/cmdline"
```

The booted slot is marked `booted` and its state `good`, and `/proc/cmdline` contains `rauc.slot=A` or `rauc.slot=B`.

## Test the rollback / ロールバックの確認

Use a bundle whose boot check fails. For example, build with a temporary change that makes `src/main.cpp` return 1, install it with `ota-push.sh`, and reboot. Expected:

1. The new slot boots and shows `DashTsumugi bench smoke: FAIL`, then `slot B marked bad` (or `A`).
2. After the next reboot, U-Boot boots the previous slot, which shows `marked good`.

A bundle that does not boot at all, such as one with a broken kernel, uses up its three attempts. Power-cycle the board three times if it hangs instead of rebooting. U-Boot then returns to the previous slot. Revert the temporary change afterwards.

## Troubleshooting / うまくいかないとき

- `rauc install` fails with a signature error: the bundle was signed with a different key than the board's keyring. Re-flash, or sign with the original key.
- `Not enough space on /data`: remove old files under `/data/bench` or `/data/ota`.
- `/data is not mounted`: the board still runs a pre-A/B image; re-flash.
- The board keeps booting the old slot: check `rauc status` and the U-Boot messages on HDMI. Three failed attempts on the new slot cause a fallback.
- U-Boot environment: `fw_printenv BOOT_ORDER BOOT_A_LEFT BOOT_B_LEFT` on the board.

`deploy-dev.sh` (app only, or `--rootfs`) still works for quick iterations. It changes the running slot in place, without rollback.
