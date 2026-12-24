# Tonal

**Native Android hardware equalizer for the SIMGOT EW300 DSP USB-C cable.**

Tonal edits the cable's five-band parametric equalizer directly over USB HID, rather than applying an Android system EQ. It is an independent, experimental companion, not an official SIMGOT application.

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-76562D.svg)](LICENSE)
![Android 8+](https://img.shields.io/badge/Android-8.0%2B-3DDC84.svg)
![Version](https://img.shields.io/badge/Version-0.5-76562D.svg)

[Features](#features) · [Supported hardware](#supported-hardware) · [How to use](#how-to-use) · [Build and install](#build-from-source) · [Documentation](#documentation) · [Acknowledgements](#acknowledgements)

## App gallery

**Tune · Edit bands · My profiles**

![Tonal light-theme equalizer, dark-theme band editor and saved profiles](docs/images/tonal-tune-profiles.png)

**Device · Dark theme · Hardware diagnostics**

![Tonal device overview in light and dark themes, and hardware diagnostics](docs/images/tonal-device-diagnostics.png)

*These are the approved v0.5 UI design previews, not live Android screenshots. The displayed profiles, connection and readback values illustrate expected states. The actual app's layout and status may differ.*

## Features

| Feature | What you can do |
|---|---|
| Hardware parametric EQ | Edit the five peak filters stored in the EW300 DSP cable directly over USB HID. |
| Interactive equalizer | Drag the five numbered points, select a band and finely adjust frequency, gain and Q. |
| Preview and comparison | Inspect the nominal response of the draft alongside the device readback or original tuning before applying. |
| 19 ready-to-use profiles | Choose from everyday and creative sound signatures. No preset is applied merely by browsing. |
| Personal profile library | Save up to 30 local profiles; search, rename, delete, and import/export single-profile text data. |
| Hardware diagnostics | Read the detected device, firmware, EQ status and read-only DAC gain. |
| Reversible validation | Test and restore a single filter before writing; optional bounded range probes verify and restore their changes. |
| Backup and recovery | Preserve the original settings, retain a pre-write snapshot, and recover from interrupted writes when verification is possible. |
| Appearance | Light, dark and system themes, accent color options, and original custom glyphs. |
| Offline and private | No internet permission, analytics, microphone access or background EQ service. |

### Sound profiles

| Built-in (10) | Fun (9) |
|---|---|
| Flat, Deep bass, Bass punch, Warm, V-shape, Vocals, Pop, Rock, Classical, Soft treble | Skyline 3D-style, Cinema Rumble, Club Drop, Live Stage, Vocal Spotlight, Retro Radio, Night Drift, Air Detail, Game Focus |

The presets are illustrative tonal EQ curves, not manufacturer calibration or measured acoustic targets. 3D-style and Game Focus are tonal adjustments, not surround or spatial audio.

## Supported hardware

| Item | Supported configuration |
|---|---|
| Cable | SIMGOT EW300 DSP, USB-C |
| USB VID:PID | `31B2:0111` |
| Product name | `SIMGOT EW300 DSP` |
| Firmware | Observed `1.0.`; descriptor revision `0x0101` |
| Android | Android 8.0+ (API 26), USB host support |
| Filters | Five peak filters; 20–12,000 stored Hz, −12 to +3 dB, Q 0.2–5 |
| Gain envelope | Sum of positive filter gains ≤ +3 dB |

Other revisions and hardware are **not supported**. The limits above are conservative application bounds, not the manufacturer's physical maxima. EQ graph is a nominal plotted control response, not a measured IEM frequency response. “3D-style” and gaming profiles are PEQ simulations, not spatial audio or surround processing.

## How to use

> **Before any DAC write or hardware test:** pause playback, remove the IEMs from your ears, keep the cable connected, and wait for verification. Tonal is experimental; the conservative app limits are not a guarantee of acoustic safety.

### 1. Install and connect

- Build and install the APK using the [instructions below](#build-from-source).
- Connect the supported EW300 DSP USB-C cable to an Android phone with USB host support.
- Open **Tonal** and grant USB access when Android asks. Open **Device → Read DAC** to retrieve the current settings.

### 2. Verify hardware

Open **Device → Hardware diagnostics → Test & restore one band**. Tonal temporarily changes one filter, reads it back and restores the exact previous settings. Confirm the restoration succeeds before tuning.

If hardware is not recognized or the readback is unexpected, stop rather than forcing a write.

### 3. Choose or customize a sound

- Open **Profiles** and select a built-in or fun preset. Selecting a profile opens **Tune** with its draft curve.
- Drag a numbered EQ point or tap **Edit band** to adjust frequency (center of the filter), gain (boost or cut in dB) and Q (how narrow or broad the filter is).
- Use **Compare original** to compare against the saved original response where available. Your draft remains a preview until you apply it.

### 4. Apply the tuning

Tap **Apply to DAC**, confirm the write, and wait for a successful readback. Only then resume listening at low volume. Flat is a zero-gain preset; to restore your cable's original tuning, use the original backup instead.

### 5. Save or share a profile

Open **Profiles → Save current tuning**, enter a name, and find it under **My profiles**. Use **Export** to copy a compatible profile in the `EW300-STUDIO` text format, or **Import profile** for a compatible export. Imported values are checked against the same app limits.

### 6. Restore or troubleshoot

If the settings fail verification or a write is interrupted, keep playback paused. Reconnect if needed, use **Read DAC**, then open **Device → Backup & restore** to recover the pending snapshot or restore the original settings. Disconnecting alone does not prove tuning was restored.

The optional **Run safe range test** checks a small number of bounded filter values and restores each verified probe; it is not a test of the physical limits of the DAC. See the [complete user and recovery guide](docs/USER_GUIDE.md).

An update built with the original package and signature can preserve existing profiles and backups; independently signed builds cannot replace an installed APK with a different signature. Back up and restore the cable settings before uninstalling.

## Build from source

Use JDK 17, Android SDK 35 and a compatible Gradle installation (AGP 8.7.3; Gradle 8.9). Open the repository root in Android Studio or run:

```sh
gradle assembleDebug
bash scripts/test.sh
```

The debug APK is generated under `build/outputs/apk/debug/`. Install it on a compatible Android phone (for example, via Android Studio or `adb install build/outputs/apk/debug/<apk-file>.apk`, substituting the actual filename). A release build requires your own signing configuration; private signing keys are deliberately excluded. See [build guide](docs/BUILD.md).

## Documentation

- [User guide and recovery](docs/USER_GUIDE.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Device protocol and limitations](docs/HARDWARE_PROTOCOL.md)
- [Testing and verification](docs/TESTING.md)
- [Build and release guide](docs/BUILD.md)
- [Privacy policy](PRIVACY.md)
- [Changelog](CHANGELOG.md) and [historical release notes](docs/RELEASE_HISTORY.md)
- [Contributing](CONTRIBUTING.md), [code of conduct](CODE_OF_CONDUCT.md), [security](SECURITY.md)

## Project status

v0.5 is pre-1.0 experimental software. Earlier versions had hardware read/write and reversible restoration verified on a physical EW300 DSP. The v0.5 build and JVM test suite passed; the new UI, safe-range test, acoustic response and unplug/reconnect persistence still need physical verification.

## Acknowledgements

Special thanks to the developers and community members whose work informed Tonal's Android hardware EQ:

- **[Chronosaur (Chronosauros)](https://github.com/Chronosauros)**, author of [Contour](https://github.com/Chronosauros/contour) (Apache-2.0). Tonal's Java protocol layer adapts Contour's KT Micro codec and reversible protocol testing strategy, with independent transport, UI and safety checks.
- **yudis**, credited in [Contour issue #100](https://github.com/Chronosauros/contour/issues/100), for contributing the EW300 DSP device report and evidence that informed Tonal's compatibility checks and read/write fixtures.
- **[Jerome O'Flaherty](https://github.com/jeromeof)**, creator of [devicePEQ](https://github.com/jeromeof/devicePEQ) (0BSD), for the upstream HID PEQ and filter-math work acknowledged by Contour. devicePEQ is not a separately bundled Tonal dependency.
- **Android developer documentation contributors**, for the [USB host API guide](https://developer.android.com/develop/connectivity/usb/host) supporting USB detection, user permissions and device communication.
- **[Headphone Zone](https://www.headphonezone.in/products/simgot-ew300)** and **[Audiophonics](https://www.audiophonics.fr/en/in-ear-earphones/simgot-ew300-dsp-p-22208.html)**, for product imagery used as visual references for generated device illustrations; no retailer images are bundled.

See the [shared acknowledgements](README.md#acknowledgements) for project-wide credits.

## License and credits

Apache-2.0. See [LICENSE](LICENSE), [NOTICE](NOTICE) and [LICENSE-contour](LICENSE-contour), and [third-party notices](THIRD_PARTY_NOTICES.md). Device protocol framing is adapted from [Contour](https://github.com/Chronosauros/contour) and the [EW300 device report](https://github.com/Chronosauros/contour/issues/100). The artwork is generated illustration, not a manufacturer photograph. Manufacturer and product names identify compatibility only.
