# ADR 0001: Development and distribution OS

Accepted direction; implementation not yet validated. 2026-11-28.

Use Raspberry Pi OS Lite for iterative development and Buildroot for distribution images. Start with 2025.02.20 LTS and upstream raspberrypi3_64_defconfig, keeping project additions in BR2_EXTERNAL. ARM64 is the first experiment; ARM32 remains a benchmark candidate. Prefer glibc and BusyBox init. Reassess the pin for security fixes before each release.

Buildroot is a build system, not a blanket license for the image. Individual package and firmware redistribution obligations apply. Keep the first image console-only, local, and without network login or vehicle access. Read-only root, first-run UI, safe settings storage and update/rollback are follow-up work.

References: https://buildroot.org/download.html ; https://buildroot.org/lts.html ; https://buildroot.org/downloads/manual/manual.html
