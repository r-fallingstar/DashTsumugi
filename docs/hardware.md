# Hardware notes / ハードウェア

Working notes for the in-vehicle build. Nothing here is a validated design; see [safety](safety.md) before connecting anything to a vehicle.

## Bench setup today

- Raspberry Pi 3 Model B Rev 1.2, bare board, no heatsink or case
- 5 V 3 A supply; no under-voltage seen so far (firmware throttle flags 0)
- HDMI monitor, Ethernet and 2.4 GHz Wi-Fi

## Planned in-vehicle unit

- The Pi plus a heatsink, in a 3D-printed enclosure that also holds an ESP32 for vehicle-side I/O.

### Enclosure: thermal

- At half clock with no heatsink, 3 minutes of 4-core load took the SoC from 47 °C to 68 °C ([bench results](bench-results/2026-12-01-rpi3b-baseline.md)). The Pi 3 firmware lowers the clock from about 60 °C and throttles hard near 80–85 °C, so a closed box needs a heatsink and an air path.
- A parked car's cabin and dashboard can exceed 60–80 °C in summer, which is above the softening point of PLA. Prefer PETG, or ASA/ABS, and check that the material is rated for the location (sun load, behind the dash).
- Re-run `dashtsumugi-bench` inside the closed enclosure at the highest expected ambient temperature. The sustained-load table should show no clock drop and throttle flags `0`.

### ESP32 role (open questions)

An ESP32 as a separate vehicle interface MCU fits the architecture's split between projection and vehicle data ([architecture](architecture.md), [ADR 0002](adr/0002-projection-first.md)). Options to decide:

- **Power and ignition:** watch ACC/ignition, ask the Pi for a clean shutdown and cut power afterwards. This avoids the ext4 recovery seen after power cuts and is needed for the OTA rule of rebooting only when safe.
- **Vehicle data:** read-only CAN, vehicle speed pulse or reverse signal for the GNSS/dead-reckoning work (roadmap M6). Keep it read-only, with no transmission onto vehicle buses ([safety](safety.md)).
- **Pi link:** UART (simple, available on GPIO 14/15, but shared with the serial console today), USB CDC, or SPI. Define a small versioned message format.
- **Isolation and supply:** 12 V automotive supply with load-dump and reverse-polarity protection, and isolation for any signal taken from the vehicle.

These need their own design notes and bench tests before any vehicle connection.
