# Tonal for macOS

Native SwiftUI and Core Audio app for Apple Silicon. Tune the sound from the current macOS output, or directly control the five filters on a supported EW300 DSP or eight peak filters on a supported Dawn Pro 2.

**v0.9.2** · Built and user-tested on MacBook Air M2 (Mac14,2). macOS 14.2+ APIs are required; other devices and all versions in that range are not comprehensively tested.

[Build & install](docs/BUILD.md) · [Architecture](docs/ARCHITECTURE.md) · [Hardware](docs/HARDWARE.md) · [Tests](docs/TESTING.md) · [Acknowledgements](#acknowledgements)

## App gallery

**System EQ — light and dark**

![System EQ light](docs/images/system-light-wide.png)
![System EQ dark](docs/images/system-dark-wide.png)

**EW300 USB DAC — light and dark**

![USB DAC light](docs/images/dac-light-wide.png)
![USB DAC dark](docs/images/dac-dark-wide.png)

**MOONDROP Dawn Pro 2 — light and compact dark**

![Dawn Pro 2 hardware EQ, light](docs/images/dawn-light-wide.png)
![Dawn Pro 2 hardware EQ, compact dark](docs/images/dawn-dark-compact.png)

**Compact layout**

![System EQ compact](docs/images/system-compact.png)

Native offscreen renders from the actual application using illustrative state and synthetic readback. These are not physical device screenshots. Wide windows show a profile inspector; smaller windows use a drawer, collapsed navigation and scrollable controls.

## Features

| System EQ | USB DAC |
|---|---|
| Ten peak filters, frequency/gain/Q editing, draggable graph | EW300 five-band or Dawn Pro 2 eight-band peak filters, draft versus readback |
| 19 factory profiles with speaker and headphone variants | 19 bounded EW300 hardware presets |
| Nine dedicated MacBook Air M2 speaker presets | Exact EW300 and Dawn Pro 2 identity and firmware guards |
| Local profiles and JSON import/export | Local saved EW300 profiles; Dawn safe draft |
| Original comparison, optional attenuation-only K-weighted energy matching | Explicit reversible test, apply and exact verification |
| Unity Flat path, preamp, stereo-linked sample-peak protection | Original and pending recovery snapshots; Dawn attenuation-only pre-gain |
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

1. Select a compatible output directly under **Sound Output** in Tonal’s sidebar, compact Output menu, or menu bar. The current output is marked. Switching stops system EQ; re-enable it explicitly.
2. Open System EQ, select or edit a profile. Flat with zero preamp leaves finite samples unchanged after startup.
3. At a low listening volume, pause playback and click Enable EQ. Allow system-audio capture if macOS requests permission.
4. Resume playback yourself. Compare original toggles dry and processed sound, using optional attenuation-only level matching. Stop EQ removes the tap and restores normal routing.
5. Inspect Signal path and Diagnostics → Tonal change for software render metrics. These are relative energy measurements, not physical acoustic measurements.

General profiles adapt to speaker or headphone output. The Air M2 group appears only with matching built-in speaker output on Mac14,2: Natural, Studio, Full, Dialogue, Music, Cinema, Acoustic, Night, and Focus. The [Apple four-speaker specifications](https://support.apple.com/en-us/111867) inform the use case; they are model-informed tonal suggestions, not measured correction or spatial DSP.

### 3. Direct USB DAC — SIMGOT EW300 DSP

1. Connect the supported SIMGOT EW300 DSP and use USB DAC → Read DAC.
2. Stop system EQ, pause playback and remove IEMs. Run Test & restore. Keep the cable connected until exact restoration is verified.
3. Select a hardware profile or adjust five filters. Preview does not alter the cable. Tap Apply to DAC, confirm and wait for full readback.
4. If verification fails or a write is interrupted, read the same DAC, then use Diagnostics → Recover interrupted write. Restore original tuning before deleting application data. Unplugging does not guarantee restoration.

### 4. Direct USB DAC — MOONDROP Dawn Pro 2

1. Connect the Dawn Pro 2, select it under **Sound Output**, and open **USB DAC → Read Dawn Pro 2**.
2. The hardware mode is distinct from the stored profile number. If the app indicates **Normal mode / hardware EQ bypassed**, pause playback, remove IEMs, hold both physical volume buttons to select **Custom EQ** (yellow), then read the device again. Tonal detects this mode directly on firmware 1.5; it does not write the mode or firmware.
3. Adjust any of the eight peak filters. Out-of-range but exactly restorable vendor settings are preserved as reference; a safe local draft is prepared. Draft pre-gain may only lower the current device pre-gain. Positive boosts are bounded by available pre-gain headroom and +3 dB total.
4. With playback paused, IEMs removed and system EQ disabled, click **Test & apply** and confirm. The first apply runs a reversible test before applying; any failure stops the operation and retains the pending backup. Alternatively use **Test & restore** without changing the draft.
5. After exact readback, resume at low volume. **Restore original** and **Recover pending** use device-specific local backups. Nothing writes to flash, so unplug/reconnect persistence is not claimed.

Dawn Pro 2 is a USB output DAC, not an accelerator for built-in Mac speakers. The app reads and writes locally through IOHID; no vendor web page or cloud service is used.

[Hardware protocol and limits](docs/HARDWARE.md).

## Current verification

DSP and protocol tests passed; 38 general preset variants and nine M2 profiles passed numeric checks. Nine native layouts rendered. In-memory Flat render preserved 64/64 test samples bit-for-bit; ordinary-level boost, sample-peak protection and stereo ratio were validated numerically. Physical Dawn Pro 2 firmware 1.5 Custom EQ detection, eight-filter read, reversible attenuation write, readback and exact restoration passed. Mac EW300 read-only communication passed. Independent Dawn pre-gain writes, arbitrary curve application, reconnection persistence, acoustic calibration and broad device compatibility remain unverified.

Compatible stereo Float32 routing and matching sample rates are required. Exclusive outputs, protected audio restrictions, Bluetooth timing and unusual formats may limit operation. Tonal stops when the route changes or no tap buffers arrive. No network transmission or recording files. Short-window K-weighted comparison and sample-peak protection are approximate, not integrated LUFS or true-peak metering; not a hearing-safety guarantee.

## Acknowledgements

Thank you to the individuals, projects and documentation teams behind the technical foundations of Tonal for macOS.

- **[Chronosaur (Chronosauros)](https://github.com/Chronosauros)** and [Contour](https://github.com/Chronosauros/contour) (Apache-2.0): the KT Micro device protocol and reversible test strategy used by Tonal's Android implementation and subsequently adapted to native macOS IOHID.
- **yudis**: credited in the [EW300 DSP device report #100](https://github.com/Chronosauros/contour/issues/100), which documents the device identity, observed register values and test fixtures for hardware control.
- **[Jerome O'Flaherty](https://github.com/jeromeof)** and [devicePEQ](https://github.com/jeromeof/devicePEQ) (0BSD): upstream HID PEQ and biquad work credited by Contour; not a separate runtime dependency.
- **[MiyukiVigil](https://github.com/MiyukiVigil)** and [Hub Moon](https://github.com/MiyukiVigil/Hub_Moon) (MIT): [Dawn Pro 2 protocol research](https://github.com/MiyukiVigil/Hub_Moon/blob/main/moondrop_hub_reverse_engineering.md), eight-band Q2.30 coefficients and the separate physical-mode read. The [official Moondrop tuning tool](https://hub.moondroplab.tech/) informed this independently implemented local driver; no vendor JavaScript or network code is bundled.
- **ITU Radiocommunication Sector**: [BS.1770](https://www.itu.int/rec/R-REC-BS.1770/en) K-weighting reference for short-window comparison.
- **Robert Bristow-Johnson** and the W3C Audio Working Group: [Audio EQ Cookbook](https://www.w3.org/TR/audio-eq-cookbook/), a reference for the standard peaking-biquad coefficients used by the native software EQ.
- **Apple developer documentation teams**: [Core Audio process taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps) and [tap mute behavior](https://developer.apple.com/documentation/coreaudio/catapmutebehavior) for the system-audio path; [MacBook Air M2 specifications](https://support.apple.com/en-us/111867) for model-specific preset context, not measured acoustic calibration.
- **[Headphone Zone](https://www.headphonezone.in/products/simgot-ew300)** and **[Audiophonics](https://www.audiophonics.fr/en/in-ear-earphones/simgot-ew300-dsp-p-22208.html)**: visual references for the generated device illustration, which also informed the generated Mac app icon. No original retailer photographs are included.

See the [shared acknowledgements](../README.md#acknowledgements). These credits do not imply endorsement or affiliation.

## Source and license

SwiftUI interface: StudioUI.swift; system model and presets: Tonal.swift; Core Audio DSP: Engine.mm; HID protocol: DAC.mm; hardware model: DACView.swift. C headers bridge the native engines. Original illustrated device art and app icon are in assets.

[Shared Apache-2.0 license](../LICENSE), [NOTICE](../NOTICE), [Hub Moon license](../LICENSE-hub-moon), [third-party notices](../THIRD_PARTY_NOTICES.md), [privacy](../PRIVACY.md).
