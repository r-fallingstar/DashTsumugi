# Pi 3 B+ bench boot / 起動確認

This is a local experimental image, not a release. Do not connect to a vehicle.
The GitHub Actions full build is manually triggered and deliberately does not upload any binary or source bundle from this public repository. Use a trusted local Linux host to generate the image for physical testing; follow [OS build instructions](os-build.md).

1. Verify the local compressed image with SHA256SUMS (integrity, not authenticity). Write it using Raspberry Pi Imager's custom image option. Confirm the destination; writing erases it.
2. With power disconnected, insert the card and attach a standard HDMI monitor and appropriate 5 V supply. No car wiring, CAN, phone or GPIO is needed.
3. Power on and check the Linux console for `DashTsumugi pre-alpha: bench scaffold only` and `DashTsumugi bench smoke: PASS`. Root login is intentionally disabled. The init script executes the smoke binary once, not a persistent service.
4. Record board, commit, image hash, power supply, monitor, cold boot time to the message, and failures. Repeat three cold boots. Report only sanitized observations, never raw logs with personal identifiers.
5. Do not assume boot success from CI. A missing visible message may also be a console/display configuration issue. Use Pi OS Lite for interactive diagnostics. A proper shutdown/recovery path is still pending; use expendable test media and avoid cutting power while the card is writing.

For baseline measurements on Raspberry Pi OS Lite (not equivalent to the Buildroot image):

```sh
uname -m
free -h
cat /proc/uptime
cat /sys/class/thermal/thermal_zone0/temp
```

No projection, GUI, hardware decoding or car integration is implemented by this boot smoke check.
