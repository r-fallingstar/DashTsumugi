# Bench OS build / OSイメージの試作

No supported downloadable image exists yet. Build only on an unprivileged Linux host, not on the Pi. The first image contains the console smoke binary, not a projection receiver or setup UI. Do not attach it to a vehicle.

Install Buildroot prerequisites (Ubuntu example):

```sh
sudo apt-get install build-essential git rsync cpio unzip bc wget file python3 libncurses-dev libssl-dev xz-utils
```

Obtain the version in `os/buildroot/version.txt` from https://buildroot.org/download.html, verify its PGP signature using a trusted upstream signing key, then extract it outside the project. Buildroot downloads additional sources during the build.

```sh
bash scripts/build-image.sh /absolute/path/to/buildroot-2025.02.20 configure
bash scripts/build-image.sh /absolute/path/to/buildroot-2025.02.20 build
```

Outputs: `out/rpi3-arm64/images/sdcard.img`, compressed image and SHA256SUMS under `dist/`, legal material under `legal-info/`. The root login is disabled by design; this first configuration is not an interactive development OS. A one-shot local console smoke check runs at boot; physical boot validation is still pending. Keep using Pi OS Lite for interactive development. Never publish the generated image until the release checklist passes.

## Legal-info audit material

`build` also produces, under `out/rpi3-arm64/legal-info/`:

| File | Purpose |
| --- | --- |
| `manifest.csv`, `host-manifest.csv`, `licenses/`, `sources/` | Buildroot legal-info (package licenses and saved sources) |
| `buildroot-<version>.tar.gz` | The exact Buildroot tree used. Buildroot's legal-info never saves itself, so it always prints `the Buildroot source code has not been saved`; this archive covers that gap |
| `show-info.json` | Machine-readable package, version, license and dependency list (input for an SBOM) |
| `build-info.txt` | DashTsumugi commit, Buildroot version/revision, archive hash, host and date |
| `dashtsumugi.config` | Final Buildroot `.config` |
| `warnings.txt` / `unexpected-warnings.txt` | All legal-info warnings / those other than the Buildroot-source one |
| `SHA256SUMS.dashtsumugi` | Checksums of the files above |

`os/buildroot/package/dashtsumugi/dashtsumugi.hash` records the SHA256 of `LICENSE`; update it whenever `LICENSE` changes, otherwise the license-file hash check fails. The full-build CI fails if `unexpected-warnings.txt` is non-empty.

Set `BR2_DL_DIR` to a persistent directory to reuse downloaded source tarballs between builds (the CI caches it). Buildroot re-verifies every download against its hash files.

`build-image.sh` cleans the output directory's build products when the Buildroot configuration changed since the last build of that directory, because Buildroot does not rebuild packages that were already built. Downloads and ccache are kept.

## Boot and partitions

The Pi firmware starts U-Boot, which boots one of two root file system slots ([A/B updates](ota.md)). The SD card has four partitions: boot (FAT), rootfs A, rootfs B and data. Each build also writes a signed update bundle (`.raucb`) to `dist/`, signed with a development key in `~/.dashtsumugi/keys` that is created on first use (`scripts/ota-keygen.sh`) and must not be committed.

## Image variants

`DASHTSUMUGI_VARIANT=bench` (the default) has no network services and no login. `DASHTSUMUGI_VARIANT=dev` adds Wi-Fi/Ethernet, key-only SSH and app deployment over the network, and builds into `out/rpi3-arm64-dev`. See [development image](dev-image.md). Never distribute dev images.

## Faster rebuilds

```sh
export BR2_DL_DIR=$HOME/.buildroot-dl          # reuse downloaded sources
export BR2_CCACHE_DIR=$HOME/.buildroot-ccache  # compiler cache location
DASHTSUMUGI_CCACHE=1 bash scripts/build-image.sh /absolute/path/to/buildroot-2025.02.20 build
```

`DASHTSUMUGI_CCACHE=1` enables Buildroot's ccache (max 3 GB) for the toolchain, kernel and packages. The first build is slightly slower while the cache fills. Buildroot does not invalidate the cache when the compiler configuration changes; delete the cache directory after changing the Buildroot version or toolchain settings. The full-build CI enables it, saves a new cache per run, and reports build time and ccache statistics in the step summary. Bump `buildroot-ccache-v1` in the workflow to purge the CI cache.

## Distribution gate

- Audit exact target packages and firmware redistribution terms; review all legal-info warnings and omissions.
- Supply complete corresponding source, patches, build/install scripts, config and notices as applicable. Do not blindly distribute host-sources or restricted blobs.
- Generate SBOM, checksums and release provenance; review licenses and vulnerabilities.
- Validate SD boot on the Pi 3 B+, display, power-loss handling and default security. No vehicle use until safety review.
- Build a first-run wizard and documented recovery path before user-facing release.

The script is a scaffold and has not yet been run end-to-end. Buildroot legal-info is an aid, not legal clearance.

For the manual full-build CI and physical boot checklist, see [bench boot](bench-boot.md). The public CI does not upload image artifacts before redistribution review.
