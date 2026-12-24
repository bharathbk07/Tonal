# Tonal for macOS

Native SwiftUI and Core Audio app for Apple Silicon. Tune the sound from the current macOS output, or directly control the five filters on a supported EW300 DSP.

**v0.6** · Built and user-tested on MacBook Air M2 (Mac14,2). macOS 14.2+ APIs are required; other devices and all versions in that range are not comprehensively tested.

[Build & install](docs/BUILD.md) · [Architecture](docs/ARCHITECTURE.md) · [Hardware](docs/HARDWARE.md) · [Tests](docs/TESTING.md) · [Acknowledgements](#acknowledgements)

## App gallery

**System EQ — light and dark**

![System EQ light](docs/images/system-light-wide.png)
![System EQ dark](docs/images/system-dark-wide.png)

**USB DAC — light and dark**

![USB DAC light](docs/images/dac-light-wide.png)
![USB DAC dark](docs/images/dac-dark-wide.png)

**Compact layout**

![System EQ compact](docs/images/system-compact.png)

Native offscreen renders from the actual application using illustrative state and synthetic readback. These are not physical device screenshots. Wide windows show a profile inspector; smaller windows use a drawer, collapsed navigation and scrollable controls.

## Features

| System EQ | USB DAC |
|---|---|
| Ten peak filters, frequency/gain/Q editing, draggable graph | Five hardware peak filters and draft versus readback |
| 19 factory profiles with speaker and headphone variants | 19 bounded hardware presets |
| Eight dedicated MacBook Air M2 speaker presets | Exact EW300 identity and firmware guard checks |
| Local profiles and JSON import/export | Local saved hardware profiles |
| Original comparison, optional attenuation-only RMS matching | Explicit reversible test, apply and exact verification |
| Peak-based attenuation, preamp, sample ceiling and signal path | Original and pending recovery snapshots |
| Relative rendered bass/mid/treble diagnostics | USB DAC discovery; unsupported devices are discovery-only |

## How to use

### 1. Build and install

On Apple Silicon with developer command-line tools:

```sh
cd macos
./build.sh
open build/Tonal.app
```

Copy the resulting locally ad-hoc signed app to Applications via Finder for Apps/Spotlight discovery. No notarized public binary or signing key is bundled. [Build guide](docs/BUILD.md).

### 2. System EQ

1. Select a compatible output in macOS Sound settings.
2. Open System EQ, select or edit a profile. Flat leaves filter gains at zero.
3. At a low listening volume, pause playback and click Enable EQ. Allow system-audio capture if macOS requests permission.
4. Resume playback yourself. Compare original toggles dry and processed sound, using optional attenuation-only level matching. Stop EQ removes the tap and restores normal routing.
5. Inspect Signal path and Diagnostics → Tonal change for software render metrics. These are relative energy measurements, not physical acoustic measurements.

General profiles adapt to speaker or headphone output. The Air M2 group appears only with matching built-in speaker output on Mac14,2: Studio, Full, Dialogue, Music, Cinema, Acoustic, Night, and Focus. The [Apple four-speaker specifications](https://support.apple.com/en-us/111867) inform the use case; they are model-informed tonal suggestions, not measured correction or spatial DSP.

### 3. Direct USB DAC

1. Connect the supported SIMGOT EW300 DSP and use USB DAC → Read DAC.
2. Stop system EQ, pause playback and remove IEMs. Run Test & restore. Keep the cable connected until exact restoration is verified.
3. Select a hardware profile or adjust five filters. Preview does not alter the cable. Tap Apply to DAC, confirm and wait for full readback.
4. If verification fails or a write is interrupted, read the same DAC, then use Diagnostics → Recover interrupted write. Restore original tuning before deleting application data. Unplugging does not guarantee restoration.

[Hardware protocol and limits](docs/HARDWARE.md).

## Current verification

DSP and protocol tests passed; 38 general preset variants and eight M2 profiles passed numeric checks. Seven native layouts rendered. System EQ listening was accepted on an M2 Mac; no acoustic calibration was performed. Read-only Mac EW300 communication succeeded; Mac hardware writes and reconnect behavior remain unverified.

Compatible stereo Float32 routing and matching sample rates are required. Exclusive outputs, protected audio restrictions, Bluetooth timing and unusual formats may limit operation. Tonal stops when the route changes or no tap buffers arrive. No network transmission or recording files. RMS matching and computed headroom are approximate; not a hearing-safety guarantee.

## Acknowledgements

Thank you to the individuals, projects and documentation teams behind the technical foundations of Tonal for macOS.

- **[Chronosaur (Chronosauros)](https://github.com/Chronosauros)** and [Contour](https://github.com/Chronosauros/contour) (Apache-2.0): the KT Micro device protocol and reversible test strategy used by Tonal's Android implementation and subsequently adapted to native macOS IOHID.
- **yudis**: credited in the [EW300 DSP device report #100](https://github.com/Chronosauros/contour/issues/100), which documents the device identity, observed register values and test fixtures for hardware control.
- **[Jerome O'Flaherty](https://github.com/jeromeof)** and [devicePEQ](https://github.com/jeromeof/devicePEQ) (0BSD): upstream HID PEQ and biquad work credited by Contour; not a separate runtime dependency.
- **Robert Bristow-Johnson** and the W3C Audio Working Group: [Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/), a reference for the standard peaking-biquad coefficients used by the native software EQ.
- **Apple developer documentation teams**: [Core Audio process taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps) and [tap mute behavior](https://developer.apple.com/documentation/coreaudio/catapmutebehavior) for the system-audio path; [MacBook Air M2 specifications](https://support.apple.com/en-us/111867) for model-specific preset context, not measured acoustic calibration.
- **[Headphone Zone](https://www.headphonezone.in/products/simgot-ew300)** and **[Audiophonics](https://www.audiophonics.fr/en/in-ear-earphones/simgot-ew300-dsp-p-22208.html)**: visual references for the generated device illustration, which also informed the generated Mac app icon. No original retailer photographs are included.

See the [shared acknowledgements](../README.md#acknowledgements). These credits do not imply endorsement or affiliation.

## Source and license

SwiftUI interface: StudioUI.swift; system model and presets: Tonal.swift; Core Audio DSP: Engine.mm; HID protocol: DAC.mm; hardware model: DACView.swift. C headers bridge the native engines. Original illustrated device art and app icon are in assets.

[Shared Apache-2.0 license](../LICENSE), [NOTICE](../NOTICE), [third-party notices](../THIRD_PARTY_NOTICES.md), [privacy](../PRIVACY.md).
