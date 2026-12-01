# Performance baseline: Raspberry Pi 3 Model B — 2026-12-01

`dashtsumugi-bench` on the bench board, run over SSH on the dev image (PR #23). Board: Raspberry Pi 3 Model B Rev 1.2, kernel 6.6.28-v8. The board was bare, with no heatsink or case, in open air at room temperature, on a 5 V 3 A supply.

The first run was invalid: the kernel's default `powersave` governor pinned the CPU at its 600 MHz minimum. `S05dashtsumugi-cpufreq` now selects `schedutil` at boot. Both runs are kept for comparison.

| Item | Run 1: 600 MHz, `powersave` | Run 2: `schedutil`, up to 1200 MHz |
| --- | --- | --- |
| Kernel start to `/sbin/init` | 4.96 s | 4.90 s |
| Memory after boot | 845 of 885 MB available | 845 of 885 MB available |
| Idle temperature | 47.2 °C | 53.7 °C |
| stress-ng matrixprod, 1 / 4 cores | 5.81 / 19.29 bogo ops/s | 11.72 / 35.35 bogo ops/s |
| stress-ng stream, 1 core | 748 MB/s read, 499 MB/s write | 868 MB/s read, 579 MB/s write |
| 180 s, 4 cores: temperature | 54.8 → 67.7 °C | 65.5 → 77.9 °C after 15 s, 82.2 °C at 60 s, peak 83.8 °C |
| 180 s, 4 cores: clock, throttle flags | 600 MHz, 0 | 1200 MHz throughout, 0 |
| SD card, sequential write with fsync | not measured | 3.0 MB/s (15 MB, limited by free space) |
| SD card, sequential read, cold cache | not measured | 21.4 MB/s |
| H.264 720p, hardware (`h264_v4l2m2m`) / software (4 threads) | 3.68x / 2.42x | 3.72x / 4.01x real time |
| H.264 1080p, hardware / software | 1.72x / 1.39x | 1.74x / 2.05x real time |

## Findings

- **Thermal headroom is the main constraint.** With no heatsink at room temperature, a full 4-core load took the SoC to 82 °C within a minute, levelling off at 83–84 °C. The throttle flags stayed 0, but that is at the edge of the firmware's 80–85 °C throttling range. A closed enclosure in a warm cabin will throttle without a heatsink and an air path; see [hardware notes](../hardware.md).
- **Hardware H.264 decoding is independent of the CPU clock**: about 1.7x real time (≈52 fps) at 1080p and 3.7x at 720p in both runs. At full clock, software decoding was slightly faster in this null-sink test, but it occupied all four cores and adds heat. Use the hardware decoder and keep the CPU for UI, audio and protocol work. This test copies decoded frames back to system memory; a zero-copy display path should do better.
- **SD write throughput is low** at 3 MB/s with fsync, on a small sample. Reads, at 21 MB/s, are near the Pi 3's SD interface limit. This matters for logging and for writing full-image updates (ADR 0003); measure again with a larger free area and other cards.
- After boot, 845 MB of 885 MB is free, leaving ample memory headroom for the projection stack.
