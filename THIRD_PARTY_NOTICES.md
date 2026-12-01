# Third-party notices

No third-party projection code or proprietary firmware is incorporated in the initial scaffold.

Research candidates (not dependencies): Crankshaft, OpenAuto, AASDK, FastCarPlay. Before integration, record upstream URL, exact revision, license/SPDX expression, notices, source distribution obligations, and any separately licensed assets or SDKs. Review compatibility with GPL-3.0 before copying or linking. Do not commit authentication credentials or proprietary binaries.

## Bench OS image components (not redistributed yet)

The local bench image built by `scripts/build-image.sh` (Buildroot `raspberrypi3_64_defconfig` plus DashTsumugi settings) contains third-party components. These are build-time downloads, not files committed to this repository. The authoritative list with exact versions is `legal-info/manifest.csv` and `legal-info/show-info.json` from each build; the summary below is informational.

| Component | Role in image | License (as declared by Buildroot) | Notes |
| --- | --- | --- | --- |
| Buildroot 2025.02.20 | Build system (not on target) | GPL-2.0+ | Tree saved as `legal-info/buildroot-<version>.tar.gz` |
| Das U-Boot 2025.01 & uboot-tools | Bootloader (`u-boot.bin`) and environment tools (`fw_printenv`/`fw_setenv`) | GPL-2.0+ | Source tarball saved by legal-info |
| RAUC 1.13 | A/B update controller (plus GLib, OpenSSL, SquashFS tools) | LGPL-2.1 (RAUC); dependencies per `legal-info/manifest.csv` | Source tarballs saved by legal-info |
| e2fsprogs | ext4 filesystem utilities | GPL-2.0, GPL-2.0+ with exception, LGPL-2.0, BSD-3-Clause, MIT | Source tarball saved by legal-info |
| Linux kernel (raspberrypi/linux fork, pinned revision) | Kernel, device trees | GPL-2.0 | Source tarball saved by legal-info |
| BusyBox | init and base commands | GPL-2.0, bzip2-1.0.6 | |
| glibc | C library | GPL-2.0+ (programs), LGPL-2.1+, BSD-3-Clause, MIT (library) | |
| GCC runtime (libstdc++, libgcc) | C++ runtime | GPL-3.0-with-GCC-exception | |
| kmod | Module tools | LGPL-2.1+ (library), GPL-2.0+ (tools) | |
| xz | Compression | 0BSD, GPL-2.0+, GPL-3.0+, LGPL-2.1+, FSFUL, FSFULLR, Public Domain (per file) | |
| Raspberry Pi firmware (`bootcode.bin`, `start.elf`, `fixup.dat`) | GPU boot firmware | Declared BSD-3-Clause by Buildroot; the firmware files carry Broadcom's redistribution licence (binary-only, Raspberry Pi devices) | Proprietary blobs: no source. Review `LICENCE.broadcom` before any redistribution |

Host-only tools (genimage, dosfstools, mtools, toolchain) are listed in `legal-info/host-manifest.csv` and are not part of the image. Do not publish an image until the distribution gate in `docs/os-build.md` passes.
