# Tonal

**An open-source native audio equalizer for Android and macOS.**

Tonal combines direct tuning of compatible SIMGOT EW300 DSP and MOONDROP Dawn Pro 2 hardware with a macOS system-wide software equalizer. It is an independent project, not an official SIMGOT, MOONDROP or Apple application.

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-76562D.svg)](LICENSE)
![Android 8+](https://img.shields.io/badge/Android-8.0%2B-3DDC84.svg)
![macOS](https://img.shields.io/badge/macOS-arm64-76562D.svg)

## Choose your platform

| Platform | Version | Main features | Documentation |
|---|---|---|---|
| Android | v0.5 | Direct five-band EW300 DSP hardware equalizer | [Android README](ANDROID.md) |
| macOS | v0.9.4 | Apple-first M2 speaker engine, responsive ten-band EQ, EW300 and Dawn Pro 2 hardware EQ | [macOS README](macos/README.md) · [Release notes](macos/docs/RELEASE_v0.9.4.md) |

### macOS

![System EQ native light interface with illustrative audio metrics](macos/docs/images/system-light-wide.png)

![Dawn Pro 2 native light interface with illustrative readback](macos/docs/images/dawn-light-wide.png)

Native offscreen app renders using synthetic data, not recordings of a physical device. [All light/dark and compact views](macos/README.md#app-gallery).

### Android

![Android equalizer and profile design previews](docs/images/tonal-tune-profiles.png)

Approved Android UI design previews, not live screenshots. [Android gallery](ANDROID.md#app-gallery).

## Features

- **System EQ (macOS):** ten interactive parametric filters, local profiles, transparent Flat mode, and stereo-linked sample-peak protection. On the 13-inch M2 MacBook Air built-in speakers, the engine uses a single clock and no separate application replay queue; Compare original returns to direct macOS playback.
- **Hardware EQ (both):** five filters on the supported EW300 DSP, explicit apply, exact readback, reversible validation and recovery backups.
- **Dawn Pro 2 (macOS):** eight hardware peak filters, attenuation-only pre-gain, actual Custom EQ mode detection, Test & apply and local recovery.
- **Output selection (macOS):** switch connected media outputs from the sidebar, compact view or menu bar.
- **Profiles:** 19 macOS software presets with speaker/headphone variants plus eleven MacBook Air M2 speaker profiles (including an explicit diagnostic profile); 19 bounded EW300 hardware presets on both platforms.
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

Copy the locally signed app to Applications in Finder for Apps/Spotlight discovery. Keep only one launchable Tonal bundle; unregister/archive obsolete build and backup copies to avoid launching the wrong version. No notarized binary is bundled. [macOS build and installation](macos/docs/BUILD.md).

## Repository layout

- **src/**, **tests/**, **scripts/**: Android native app and tests (original Gradle layout).
- **docs/**: Android architecture, protocol, testing, user guide and previews.
- **macos/**: independent SwiftUI / Objective-C++ app, assets, documentation and native UI renders.
- **ANDROID.md**: dedicated Android feature and usage overview.
- **LICENSE**: shared Apache-2.0 license; independent platform builds and versions.

## Compatibility, safety and status

Android requires Android 8+ and USB host support. Hardware controls require the exact supported EW300 DSP identity or, on macOS only, the Dawn Pro 2 firmware and HID identity. Discovering another USB DAC does not imply hardware EQ support. macOS targets Apple Silicon and stereo Core Audio routes with matching sample rates, and was built on a 13-inch M2 MacBook Air (Mac14,2). The new single-clock speaker path is restricted to that model and validated built-in output; other compatible stereo outputs retain the earlier separate capture/output path. Other systems and outputs need validation.

**Pause playback and remove IEMs before hardware writes or tests. Keep the cable connected until exact verification is complete.** Tonal is experimental; its limits and graphs are not measured acoustic response or guaranteed hearing protection.

Android software tests passed and earlier physical EW300 read/write/restore worked. On the 13-inch M2 MacBook Air, macOS v0.9.4 DSP, transport, hardware protocol, profile-switch and eleven native layout checks passed. A 15-second flat single-clock trial processed 719,872 stereo frames with equal input/output frame counts and no detected faults; the listener reported it sounded the same as native. The user later confirmed the v0.9.4 EQ difference was audible. Physical Dawn Pro 2 firmware 1.5 reversible attenuation write, readback and exact restoration previously passed in v0.9.2. Mac EW300 writes, independent Dawn pre-gain writes, reconnect persistence, broad output compatibility, acoustic calibration and subjective superiority over Apple’s own sound are not established.

## Documentation

- [Android features and usage](ANDROID.md) · [Architecture](docs/ARCHITECTURE.md) · [Testing](docs/TESTING.md)
- [macOS features and usage](macos/README.md) · [Architecture](macos/docs/ARCHITECTURE.md) · [Build](macos/docs/BUILD.md) · [Testing](macos/docs/TESTING.md)
- [Shared hardware protocol](docs/HARDWARE_PROTOCOL.md) · [macOS hardware adapter](macos/docs/HARDWARE.md)
- [Changelog](CHANGELOG.md) · [macOS v0.9.4 release notes](macos/docs/RELEASE_v0.9.4.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Privacy](PRIVACY.md) · [Security](SECURITY.md)

## Acknowledgements

Tonal builds on the work of open-source developers, community testers and technical documentation. Thank you to the people who made this work possible.

| Contributor / reference | Contribution |
|---|---|
| **[Chronosaur (Chronosauros)](https://github.com/Chronosauros)** and the [Contour project](https://github.com/Chronosauros/contour) | Primary reference for the KT Micro USB HID protocol, register framing and reversible read/write testing used in both Tonal apps. Apache-2.0. |
| **yudis** | Credited community contributor in [Contour's EW300 DSP device report #100](https://github.com/Chronosauros/contour/issues/100), which provided the device fingerprint, observed firmware and EQ data, and protocol test fixtures. |
| **[Jerome O'Flaherty](https://github.com/jeromeof)** and [devicePEQ](https://github.com/jeromeof/devicePEQ) | Upstream open-source work credited by Contour for HID PEQ protocols and biquad mathematics (0BSD). Acknowledged as part of the reference project's lineage, not a separate Tonal dependency. |
| **[MiyukiVigil](https://github.com/MiyukiVigil)** and [Hub Moon](https://github.com/MiyukiVigil/Hub_Moon) | Dawn Pro 2 USB HID protocol analysis, Q2.30 coefficient mapping and actual physical EQ-mode read; original project MIT. [Moondrop official tuning tool](https://hub.moondroplab.tech/) is the underlying reference, not a runtime dependency. |
| **Robert Bristow-Johnson** and the W3C Audio Working Group | [Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/), a technical reference for the standard peaking-biquad filter mathematics used in the macOS EQ. The [ITU-R BS.1770 recommendation](https://www.itu.int/rec/R-REC-BS.1770/en) informs short-window K-weighted energy comparison. |
| **Android / Apple developer documentation teams** | [Android USB Host APIs](https://developer.android.com/develop/connectivity/usb/host), [Core Audio taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps) and [MacBook Air M2 specifications](https://support.apple.com/en-us/111867). |
| **Headphone Zone and Audiophonics** | [Headphone Zone](https://www.headphonezone.in/products/simgot-ew300) and [Audiophonics](https://www.audiophonics.fr/en/in-ear-earphones/simgot-ew300-dsp-p-22208.html) product images served as visual references for generated device artwork. No original retailer photographs are bundled. |

See the [Android acknowledgements](ANDROID.md#acknowledgements) and [macOS acknowledgements](macos/README.md#acknowledgements) for platform-specific details.

## License and credits

[Apache 2.0](LICENSE). See [NOTICE](NOTICE), [third-party notices](THIRD_PARTY_NOTICES.md) and the preserved [Contour license](LICENSE-contour) and [Hub Moon license](LICENSE-hub-moon). Tonal's app interfaces and safety layers are independently implemented; upstream app binaries and UI are not bundled. App icons and device illustrations are generated artwork, not manufacturer photographs. Credits do not imply affiliation or endorsement; product names identify compatibility only.
