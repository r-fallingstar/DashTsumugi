# Safety / 安全方針

Experimental infotainment software, not a safety-certified vehicle product.

- No control of steering, brakes, powertrain or safety-critical ECUs. No CAN transmission during initial development; use hardware listen-only mode where supported.
- Do not connect vehicle signals directly to GPIO. Verify pinout, voltage, grounding and protection with appropriate instrumentation and qualified assistance.
- Maintain independent OEM fallback, reverse camera priority, climate controls and warning visibility even during crash, boot and power failure.
- Validate power transient protection, shutdown, thermal limits and standby current before vehicle integration.
- No on-road testing of unvalidated equipment; use bench and stationary checks first. Never interact with a development console while driving.
- No mandatory telemetry; do not commit raw vehicle logs, VINs, location histories, proprietary manuals or firmware.
- Treat missing/stale sensor data as invalid. Never claim navigation accuracy or roadworthiness without evidence.

- Driver-visible entertainment video is disabled unless a trustworthy, fresh parked-state signal confirms safe parking; stale, missing or contradictory data must disable it. Do not bypass phone projection restrictions.
- Optional ADAS research is isolated, advisory-only and initially bench/offline. No actuation of steering, brakes or propulsion, no replacement of OEM safety systems, and no reliance on experimental alerts for driving safety. Deployment requires separate validation and applicable legal review.
