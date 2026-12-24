# Tonal

**An open-source native audio equalizer for Android and macOS.**

Tonal combines direct tuning of the SIMGOT EW300 DSP USB-C cable with a macOS system-wide software equalizer. It is an independent project, not an official SIMGOT or Apple application.

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-76562D.svg)](LICENSE)
![Android 8+](https://img.shields.io/badge/Android-8.0%2B-3DDC84.svg)
![macOS](https://img.shields.io/badge/macOS-arm64-76562D.svg)

## Choose your platform

| Platform | Version | Main features | Documentation |
|---|---|---|---|
| Android | v0.5 | Direct five-band EW300 DSP hardware equalizer | [Android README](ANDROID.md) |
| macOS | v0.6 | Ten-band system stereo EQ, plus direct EW300 hardware EQ | [macOS README](macos/README.md) |

### macOS

![System EQ native light interface with illustrative audio metrics](macos/docs/images/system-light-wide.png)

![USB DAC native dark interface with illustrative readback](macos/docs/images/dac-dark-wide.png)

Native offscreen app renders using synthetic data, not recordings of a physical device. [All light/dark and compact views](macos/README.md#app-gallery).

### Android

![Android equalizer and profile design previews](docs/images/tonal-tune-profiles.png)

Approved Android UI design previews, not live screenshots. [Android gallery](ANDROID.md#app-gallery).

## Features

- **System EQ (macOS):** ten interactive parametric filters, local profiles, level-matched original comparison, peak-based headroom, and real-time signal-path metrics.
- **Hardware EQ (both):** five filters on the supported EW300 DSP, explicit apply, exact readback, reversible validation and recovery backups.
- **Profiles:** 19 macOS software presets with speaker/headphone variants plus eight MacBook Air M2 speaker presets; 19 bounded hardware presets on both platforms.
- **Design:** native light/dark/system themes, custom glyphs, device artwork, responsive macOS layouts.
- **Privacy:** local processing and preferences; no accounts, analytics, recording files or backend. macOS needs system-audio permission for software EQ and does not use the microphone.

## Build

**Android (existing root project):** JDK 17, Android SDK 35 and Gradle 8.9.

```sh
gradle assembleDebug
bash scripts/test.sh
```

[Android build and installation](docs/BUILD.md).

**macOS (Apple Silicon):** macOS 14.2+ APIs and Apple developer command-line tools.

```sh
cd macos
./build.sh
open build/Tonal.app
```

Copy the locally signed app to Applications in Finder for Apps/Spotlight discovery. No notarized binary is bundled. [macOS build and installation](macos/docs/BUILD.md).

## Repository layout

- **src/**, **tests/**, **scripts/**: Android native app and tests (original Gradle layout).
- **docs/**: Android architecture, protocol, testing, user guide and previews.
- **macos/**: independent SwiftUI / Objective-C++ app, assets, documentation and native UI renders.
- **ANDROID.md**: dedicated Android feature and usage overview.
- **LICENSE**: shared Apache-2.0 license; independent platform builds and versions.

## Compatibility, safety and status

Android requires Android 8+ and USB host support. Hardware controls require the exact supported EW300 DSP identity; discovering another USB DAC does not imply hardware EQ support. macOS targets Apple Silicon and stereo Core Audio routes with matching sample rates, and was built on an M2 Mac. Other systems and outputs need validation.

**Pause playback and remove IEMs before hardware writes or tests. Keep the cable connected until exact verification is complete.** Tonal is experimental; its limits and graphs are not measured acoustic response or guaranteed hearing protection.

Android software tests passed and earlier physical hardware read/write/restore worked. Mac system EQ was accepted in listening feedback; DSP, protocol and seven native layout checks passed. The Mac EW300 readback was verified, but physical Mac hardware writes, comprehensive output compatibility and reconnect persistence are not claimed.

## Documentation

- [Android features and usage](ANDROID.md) · [Architecture](docs/ARCHITECTURE.md) · [Testing](docs/TESTING.md)
- [macOS features and usage](macos/README.md) · [Architecture](macos/docs/ARCHITECTURE.md) · [Build](macos/docs/BUILD.md) · [Testing](macos/docs/TESTING.md)
- [Shared hardware protocol](docs/HARDWARE_PROTOCOL.md) · [macOS hardware adapter](macos/docs/HARDWARE.md)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Privacy](PRIVACY.md) · [Security](SECURITY.md)

## License and credits

[Apache 2.0](LICENSE). See [NOTICE](NOTICE), [third-party notices](THIRD_PARTY_NOTICES.md) and the preserved [Contour license](LICENSE-contour). Tonal adapts the EW300 register framing from Contour and its public device report. App icons and device illustrations are generated artwork, not manufacturer photographs. Product names identify compatibility only.
