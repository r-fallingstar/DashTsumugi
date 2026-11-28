# Architecture / アーキテクチャ

Proposed architecture, not an implemented interface contract.

```mermaid
flowchart TD
  AA[Android Auto backend] --> Core
  CP[CarPlay backend] --> Core
  Core[Session and media core] --> Platform[Linux media and input platform]
  Core <--> Vehicle[Vehicle data service]
  Vehicle <--> Adapter[Vehicle-specific adapter]
  Adapter <--> HW[Read-only sensors and isolated OEM interface]
  Platform --> Display[Display and audio]
```

- Projection backends are independent, and only one session is active at a time. CarPlay dongle support is a research option, not a validated integration.
- Core owns lifecycle, media routing and input dispatch; avoid Electron and unnecessary desktop services on low-memory systems.
- Vehicle adapter exposes timestamped speed (m/s), direction, position, validity and freshness. Missing data must not become a valid zero. Use monotonic time for age checks.
- Separate OEM display switching and physical fallback from the application; the OEM system must remain available if Linux or power fails.
- Target C++20, CMake, ARM32/ARM64/x86_64. Compare 32-bit and 64-bit on the Pi 3 B+ before selecting a deployment image.
- Evaluate V4L2 hardware decoding, DRM/KMS and low-copy rendering on actual target OS; no guarantee of compatibility yet.
- A small MCU may handle pulse capture, watchdog and power management independently; bench simulation precedes hardware work.
- Keep vehicle-specific pinouts and display timing out of the common core.

Performance targets (not measured): 30 fps baseline, 60 fps stretch, under 100 ms touch-to-display latency, OS/application ready within 10 seconds if feasible. Measure phone connection separately.

## Optional extensions

See [ADR 0002](adr/0002-projection-first.md). Optional media, vehicle insights, camera and advisory ADAS research must not block or degrade projection. Use capability-based activation, isolated processes and bounded local data interfaces. OEM fallback is independent of extensions. No safety-critical vehicle actuation.
