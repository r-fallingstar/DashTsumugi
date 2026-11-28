# ADR 0002: Projection-first modular scope

Accepted direction, 2026-11-28. Interfaces are proposed, not implemented.

Keep the core small: session lifecycle, independent projection backends, media/input arbitration, capability discovery, vehicle sensor interface and platform abstraction. Start with generic HDMI on a Pi 3 B+; do not require vehicle hardware or optional plugins to test a projection session.

Extensions are separately enabled processes or packages; avoid an in-process plugin ABI commitment until interfaces stabilize. Use versioned, bounded, local read-only data interfaces for optional consumers. Do not allow extensions to command safety-critical buses, override OEM fallback, or block core startup. Expensive vision research should run independently of projection. Default-deny access to sensitive devices and raw vehicle data.

Benchmark frame pacing, dropped frames, touch-to-display latency, memory, CPU, thermal throttling, startup and phone reconnection on actual hardware. Choose media libraries and OS architecture after measurement and license review. Set a hardware budget before production design; no cost or performance guarantees yet.

Driver-visible entertainment video requires positively verified parked state; unknown, stale or contradictory state disables video. ADAS remains advisory research, not a production safety system. See ../safety.md and ../vision.md.
