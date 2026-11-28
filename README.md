# DashTsumugi

**Keep your car. Upgrade your drive.**

An affordable, modular, lightweight automotive infotainment retrofit platform for Linux, especially for vehicles with factory navigation that cannot readily be replaced. Our goal is a modern, responsive navigation and media experience while preserving OEM displays and functions.

[日本語](README.ja.md) | [Architecture](docs/architecture.md) | [Roadmap](docs/roadmap.md) | [Safety](docs/safety.md)

## Status: pre-alpha

This is an experimental development project. No smartphone projection or vehicle integration is implemented or validated yet. Do not install this prototype in a vehicle.

## Goals

Smartphone projection comes first. See [product vision](docs/vision.md) for optional media, vehicle information and advisory ADAS research. These extensions are not required for the core.

- Android Auto and Apple CarPlay projection, subject to protocol and licensing feasibility.
- Low-latency rendering and fast startup on modest hardware.
- Vehicle speed, GNSS and dead reckoning, subject to phone-side validation.
- Vehicle-specific adapters that preserve OEM displays and functions.
- Local-first operation without mandatory telemetry.

Initial bench platform: Raspberry Pi 3 Model B+ (1 GB RAM). Initial vehicle target: Toyota Crown S210 facelift, AWS210 hybrid. Neither target is validated.

## Build the host smoke test

Requires CMake 3.20+ and a C++20 compiler.

```sh
cmake -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
./build/dashtsumugi
```

## License and independence

GPL-3.0; see [LICENSE](LICENSE). Third-party integrations require separate license review. This independent project is not endorsed by Apple, Google, Toyota or Raspberry Pi. See [TRADEMARKS.md](TRADEMARKS.md).

## OS image development

See [bench OS build](docs/os-build.md). No downloadable image is available yet.
