# Tonal

**Native Android hardware equalizer for the SIMGOT EW300 DSP USB-C cable.**

Tonal edits the cable's five-band parametric equalizer directly over USB HID, rather than applying an Android system EQ. It is an independent, experimental companion, not an official SIMGOT application.

![Illustrative EW300 DSP artwork](src/main/res/drawable-nodpi/device_art.png)

## Features

- Five-band graphical PEQ with editable frequency, gain and Q.
- 19 built-in profiles and a local library of up to 30 saved profiles; text import/export.
- Light, dark and system themes, native system fonts and custom thin vector icons.
- Device identification, firmware/guard readback, reversible write test and exact-value verification.
- Original tuning backup, interrupted-write recovery and an optional bounded range test.
- No internet permission, analytics, background EQ service or microphone access.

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

## Quick start

1. Pause playback and remove the IEMs from your ears.
2. Connect the EW300 DSP cable, open Tonal, grant USB access, and read the DAC.
3. Run the reversible test. Do not disconnect until it finishes. Confirm the original tuning was restored.
4. Preview a profile or edit bands; only **Apply** sends changes to the DAC.
5. Verify the result before resuming at low volume. If interrupted, read the device and use recovery. Do not assume unplugging restores tuning.

An update built with the original package and signature can preserve existing profiles and backups; independently signed builds cannot replace an installed APK with a different signature. Back up and restore the cable settings before uninstalling.

## Build from source

Use JDK 17, Android SDK 35 and a compatible Gradle installation (AGP 8.7.3; Gradle 8.9). Open the repository root in Android Studio or run:

```sh
gradle assembleDebug
bash scripts/test.sh
```

The debug APK is generated under `build/outputs/apk/debug/`. A release build requires your own signing configuration; private signing keys are deliberately excluded. See [build guide](docs/BUILD.md).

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

## License and credits

Apache-2.0. See [LICENSE](LICENSE), [NOTICE](NOTICE) and [LICENSE-contour](LICENSE-contour), and [third-party notices](THIRD_PARTY_NOTICES.md). Device protocol framing is adapted from [Contour](https://github.com/Chronosauros/contour) and the [EW300 device report](https://github.com/Chronosauros/contour/issues/100). The artwork is generated illustration, not a manufacturer photograph. Manufacturer and product names identify compatibility only.
