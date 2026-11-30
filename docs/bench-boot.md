# Pi 3 B+ bench boot / 起動確認

This is a local experimental image, not a release. Do not connect to a vehicle.
The GitHub Actions full build is manually triggered and deliberately does not upload any binary or source bundle from this public repository. Use a trusted local Linux host to generate the image for physical testing; follow [OS build instructions](os-build.md).

1. Verify the local compressed image with SHA256SUMS (integrity, not authenticity). Write it using Raspberry Pi Imager's custom image option. Confirm the destination; writing erases it.
2. With power disconnected, insert the card and attach a standard HDMI monitor and appropriate 5 V supply. No car wiring, CAN, phone or GPIO is needed.
3. Power on. After the kernel log, the screen clears and shows the DashTsumugi logo at the top, with the console text below it (see [branding](branding.md); add `dashtsumugi.nosplash` to `cmdline.txt` to keep the kernel log). Check the HDMI text console for `DashTsumugi pre-alpha: bench scaffold only` and `DashTsumugi bench smoke: PASS (uptime N.NNs)`. The uptime is seconds since kernel start when the check ran; record it as the boot time. The lines are written to both HDMI (`tty1`) and the serial console (`ttyAMA0`, 115200 baud on GPIO 14/15). Root login is intentionally disabled. The init script executes the smoke binary once, not a persistent service.
4. Record board, commit, image hash, power supply, monitor, cold boot time to the message, and failures. Repeat three cold boots. Report only sanitized observations, never raw logs with personal identifiers.
5. Do not assume boot success from CI. A missing visible message may also be a console/display configuration issue. Use Pi OS Lite for interactive diagnostics. A proper shutdown/recovery path is still pending; use expendable test media and avoid cutting power while the card is writing.

For baseline measurements on Raspberry Pi OS Lite (not equivalent to the Buildroot image):

```sh
uname -m
free -h
cat /proc/uptime
cat /sys/class/thermal/thermal_zone0/temp
```

Recorded results: [2026-11-29, Pi 3 B+](bench-results/2026-11-29-rpi3bplus.md).

## Building on Windows (WSL2)

Buildroot needs Linux. On Windows 10/11, use WSL2 with Ubuntu 24.04 (`wsl --install -d Ubuntu-24.04` in an administrator PowerShell, then reboot). Keep everything inside the Linux file system (`~`), not `/mnt/c`: it is much faster and avoids permission problems. Allow about 20 GB of free space and 1-2 hours for the first build.

```sh
sudo apt-get update
sudo apt-get install -y build-essential git rsync cpio unzip bc wget file python3 libncurses-dev libssl-dev xz-utils bzip2 patch perl cmake
git clone https://github.com/r-fallingstar/DashTsumugi.git ~/DashTsumugi
git clone --depth 1 --branch "$(cat ~/DashTsumugi/os/buildroot/version.txt)" https://gitlab.com/buildroot.org/buildroot.git ~/buildroot
cd ~/DashTsumugi
# WSL appends Windows paths containing spaces; Buildroot refuses to build with them.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export BR2_DL_DIR=$HOME/.buildroot-dl BR2_CCACHE_DIR=$HOME/.buildroot-ccache
DASHTSUMUGI_CCACHE=1 bash scripts/build-image.sh ~/buildroot build
cd out/rpi3-arm64/dist && sha256sum -c SHA256SUMS
```

The image is then at `\\wsl.localhost\Ubuntu-24.04\home\<user>\DashTsumugi\out\rpi3-arm64\dist\DashTsumugi-rpi3-arm64-bench.img.xz` in Windows Explorer. In Raspberry Pi Imager choose *Raspberry Pi 3*, *Use custom*, that file and the SD card. Answer **No** to OS customisation: the image does not use it.

The git clone of Buildroot trusts GitLab over HTTPS; for stronger assurance use the signed release tarball as described in [OS build instructions](os-build.md).

## Bench record template

```text
Date:
Board: Raspberry Pi 3 Model B+ (rev from board silkscreen)
DashTsumugi commit (legal-info/build-info.txt):
Image SHA256 (dist/SHA256SUMS):
SD card (brand / size):
Power supply (rated V / A):
Monitor / HDMI cable:
Cold boot 1: message seen? PASS/FAIL, uptime s, rainbow screen/undervoltage icon?
Cold boot 2:
Cold boot 3:
Notes / failures (no personal identifiers):
```

No projection, GUI, hardware decoding or car integration is implemented by this boot smoke check.
