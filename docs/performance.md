# Performance baseline / 性能測定

Roadmap M1 needs a measured baseline on the bench board before choosing the GUI and media stack ([ADR 0002](adr/0002-projection-first.md)). The development image includes `dashtsumugi-bench`, which runs on the board and prints a Markdown report. The report is also saved as `/root/bench-YYYYMMDD-HHMMSS.md`.

## Run

Connect over SSH ([development image](dev-image.md)) and run:

```sh
dashtsumugi-bench
```

A full run takes about 5 minutes and includes 3 minutes of sustained load. `dashtsumugi-bench --quick` takes about 2 minutes. Run it with the board in its normal case and position, on the power supply you intend to use, because temperature and supply voltage change the results. To copy the report to the PC, run this on the PC (WSL, or `ssh.exe` from PowerShell):

```sh
ssh root@<board-ip> 'cat /root/bench-*.md' > bench-report.md
```

## What it measures

| Area | Method | Why it matters |
| --- | --- | --- |
| Board state | model, kernel, memory, CPU governor and clock, temperature, firmware throttle flags | Context for every other number; under-voltage silently lowers performance |
| Boot | kernel time to `/sbin/init`; the PASS line on HDMI shows when init scripts finish | Fast start-up goal |
| CPU | `stress-ng` matrixprod on 1 and 4 cores | Headroom for UI, audio and protocol work |
| Memory | `stress-ng` stream | Frame copies and compositing |
| Sustained load | 4 cores for 180 s, sampling temperature, clock and throttle flags every 15 s | A head unit runs for hours in a warm cabin |
| SD card | 64 MB `dd` write with fsync and cold-cache read | Boot, logging and update times |
| H.264 decode | 720p and 1080p clips made on the board with the VideoCore encoder, decoded with `h264_v4l2m2m` (hardware) and the software decoder | Smartphone projection streams H.264 video |

Not covered yet: 3D/GPU rendering, which needs the vc4 KMS display stack and Mesa; decode-to-display latency; audio; touch latency. These follow once a display stack is chosen.

## Reading the results

- **Throttle flags** should read `0x0`. Bit 16 (`0x10000`) means under-voltage has occurred since boot: use a better 5 V supply before trusting other numbers. Bits 17 and 18 mean the clock was capped or throttled.
- **Sustained load**: the Pi 3 starts reducing the clock at around 60 °C (soft limit) and throttles hard near 80–85 °C. A falling clock in the table means a heatsink or airflow is needed in the enclosure.
- **H.264 decode speed** is relative to real time at 30 fps. Hardware decoding above 1.0x at 1080p leaves room for projection; software decoding is shown to quantify the hardware decoder's benefit.
- Bogo-op scores are only comparable between runs of this tool on the same image.

Enclosure and power plans are tracked in [hardware notes](hardware.md). Record results in `docs/bench-results/` with the board, power supply, cooling and image commit. Results so far: [2026-12-01, first run, invalid because of the governor](bench-results/2026-12-01-rpi3b-baseline.md).

The board has no real-time clock. Set it from the PC before a run so that the report's timestamp is right:

```sh
ssh root@<board-ip> "date -s @$(date +%s)"
```

From WSL with Windows OpenSSH, use `/mnt/c/Windows/System32/OpenSSH/ssh.exe` instead of `ssh`.
