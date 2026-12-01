# Performance baseline: Raspberry Pi 3 Model B — 2026-12-01 (first run)

First `dashtsumugi-bench` run on the bench board: dev image from PR #23 (`c534b7b`), installed with `deploy-dev.sh --rootfs`. Board: Raspberry Pi 3 Model B Rev 1.2, kernel 6.6.28-v8, bare board with no heatsink or case, 5 V 3 A power supply, open air at room temperature.

**This run is not representative of the board's performance.** The kernel's default CPU frequency governor was `powersave`, which pinned the CPU at its 600 MHz minimum instead of 1200 MHz for the whole run. `S05dashtsumugi-cpufreq` now selects `schedutil` (or `ondemand`) at boot; the numbers below must be re-measured.

| Item | Result at 600 MHz |
| --- | --- |
| Kernel start to `/sbin/init` | 4.96 s |
| Memory after boot | 845 of 885 MB available |
| Idle temperature | 47.2 °C |
| stress-ng matrixprod, 1 / 4 cores | 5.81 / 19.29 bogo ops/s |
| stress-ng stream, 1 core | 748 MB/s read, 499 MB/s write |
| 180 s, 4 cores | 54.8 → 67.7 °C, clock 600 MHz, throttle flags 0 |
| SD card | not measured: the 64 MB test file did not fit in the free space, and BusyBox `dd` prints no rate (both fixed) |
| H.264 720p, hardware (`h264_v4l2m2m`) / software | 3.68x / 2.42x real time |
| H.264 1080p, hardware / software | 1.72x / 1.39x real time |

Observations:

- Even at half clock, hardware decoding of 1080p H.264 ran at 1.7x real time, and 720p at 3.7x.
- The temperature was still rising after 180 s at 600 MHz, reaching 67.7 °C. At 1200 MHz the board will pass the 60 °C soft limit sooner and may approach throttling; plan for a heatsink in an enclosure.
- The software decoder was close to the hardware decoder in throughput, but it uses all four CPU cores; the hardware path leaves the CPU free for UI and protocol work.
- The board clock reads 1970 after boot (no RTC or network time); `deploy-dev.sh` now sets it from the PC.
