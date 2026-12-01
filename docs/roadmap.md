# Roadmap

All milestones are development goals, not compatibility promises or delivery dates. See [product vision](vision.md).

## Core

- [x] M0a: repository, host smoke test and initial CI.
- [ ] M0b: dependency and trademark review.
- [ ] M1: Buildroot bench image, Pi 3 B+ performance baseline, compare OS architectures. Bench image builds in CI and boots on a Pi 3 B+ ([2026-11-29](bench-results/2026-11-29-rpi3bplus.md)); performance baseline measured ([2026-12-01](bench-results/2026-12-01-rpi3b-baseline.md)): 1080p H.264 hardware decode ≈1.7x real time; thermal headroom is the main constraint. GPU/3D and display latency pending.
- [ ] M2: wired Android Auto, touch, audio and microphone; validate current phone interoperability.
- [ ] M3: Apple CarPlay feasibility, including dongle/backend and licensing review.
- [ ] M4: wireless connectivity, automatic reconnection, latency and boot optimization. Network updates: developer deploy over SSH done; A/B image updates with rollback planned ([ADR 0003](adr/0003-ota-updates.md)).
- [ ] M5: AWS210 OEM display, touch, audio, reverse and power interfaces; independent fallback validation.
- [ ] M6: simulated speed/location injection, isolated pulse capture, GNSS/IMU; verify phone-side positioning behavior.
- [ ] M7: first-run setup, flashable images, recovery, source and license distribution audit.
- [ ] M8: stationary integration, controlled validation, independent safety review and release readiness.

## Independent future extensions

- Media: local music and secure-park-only video.
- Vehicle Insights: hybrid monitor, fuel/electric economy and trip history.
- Camera and ADAS: offline/bench advisory perception and warnings; no vehicle actuation.
- Native navigation and additional vehicle/SBC adapters.

Optional extensions must not become blockers for smartphone projection. Do not purchase or integrate hardware solely on the basis of unverified research notes.
