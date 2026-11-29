# Branding / ロゴ

| File | Use |
| --- | --- |
| `assets/logo/dashtsumugi-mark.svg` | Mark only (icons, small spaces); light strokes for dark backgrounds |
| `assets/logo/dashtsumugi-logo-dark.svg` | Mark and wordmark for dark backgrounds (README dark theme, boot splash) |
| `assets/logo/dashtsumugi-logo-light.svg` | Mark and wordmark for light backgrounds |

The mark is a dome (the dashboard hood) over two interlaced strands: *tsumugi* (紡ぎ), spinning separate threads into one. Colours: light `#E8EAED`, dark `#202124`, accent `#2E8FCB`, subtitle `#8A9BB0` / `#5F6B7A`.

The wordmark uses the system sans-serif font (Segoe UI, Helvetica Neue, Helvetica or Arial), so it renders slightly differently per platform. Convert the text to outlines before using the logo in print.

The artwork is part of this repository and is licensed under GPL-3.0-only like the rest of the code. The project name and logo are not registered trademarks; see [TRADEMARKS.md](../TRADEMARKS.md).

## Boot splash

On the bench image, `S99dashtsumugi` clears the HDMI console and runs `dashtsumugi --splash /dev/fb0 /dev/tty1`. Like the kernel boot logo, this draws the dark logo at the top-left of the Linux framebuffer (16, 24 or 32 bpp true colour) with a 16 px margin. It then moves the `tty1` cursor below the logo, so the console text that follows appears underneath it. The logo scrolls away once the console fills the screen. The 960 px version is used on screens at least 1200 px wide, otherwise the 480 px one. Add `dashtsumugi.nosplash` to `cmdline.txt` on the boot partition to keep the kernel log on screen. The Raspberry Pi logos at the top of the screen are the kernel's boot logo and are not replaced yet.

The splash bitmaps in `src/splash_data.hpp` are generated. After changing the dark logo, regenerate them by rendering the SVG at 960×270 and 480×135 on a black background (any SVG renderer; Chromium was used), then:

```sh
python3 scripts/png-to-splash.py src/splash_data.hpp logo_960=splash-960.png logo_480=splash-480.png
```
