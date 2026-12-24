# Tonal v0.5 — EW300 DSP

An update install over v0.4, v0.3, v0.2 or v0.1 with the same package and signer preserves the backup preferences and saved profiles. Do not uninstall before updating.

Independent native Android companion for the SIMGOT EW300 DSP cable reported as USB VID 31B2, PID 0111, product name "SIMGOT EW300 DSP", firmware descriptor bcdDevice 0x0101, HID interface 3, matching report descriptor and 16-byte endpoints. This is **hardware PEQ**, not Android's phone equalizer. It uses the cable's vendor HID interface only and requests no internet/audio/recording permissions.

## First run — safe check
1. Stop the previous EW300 EQ software app and other phone equalizers. Pause playback and take the IEMs out of your ears.
2. Install Tonal, attach the DSP version, tap "Read DAC settings", and allow Android's USB device permission. The app checks the exact product name, device ID, HID report descriptor, endpoints, and full PEQ register readback first. A USB ID alone is not sufficient. If it rejects the device or read fails, don't attempt to send arbitrary commands.
3. Screenshot the detected settings. If hardware EQ is enabled and firmware/values match the supported profile, tap "Test & restore one band". Read-only is intentional on unknown firmware, unexpected settings, positive digital gain or an OFF hardware EQ switch. The test is explicitly confirmed and backed up; it changes only the first band to the same test parameters used in Contour's device report and checks that the original bytes are restored.
4. If successful, edit five peak bands (stored Hz, dB and Q), optionally save a phone preset, then explicitly Apply and verify. Changes are made in the cable's DSP registers; no phone AudioEffect is used. Do not use any other DAC app concurrently. Pause playback and remove earphones for writes. Resume music at low volume only after successful readback.
5. If a test or apply reports a failure after writing, keep the cable and application installed. The pre-write backup remains; read the cable again and choose "Recover interrupted write". The original snapshot can also be restored explicitly. Restore only on the same cable. If the hardware stops responding, disconnect and reconnect; do not flash firmware or reset with an unrelated tool.

## What's new in Tonal v0.5
- Tonal is the five-letter launcher and in-app name. The adaptive launcher icon uses the original generated EW300 DSP IEM artwork; the same package and signing certificate preserve existing saved profiles, backup data and verification proof on update.
- Refined native interface: hardware-inspired light and dark themes (system mode default, optional Android 12+ system wallpaper accent), system default font and scalable text, original thin vector glyphs, a larger auto-ranging EQ graph and selected band values. Drag a graph point, tap a band, or open Edit band for fine sliders, +/- steps and tappable precise numeric values. Nothing is written until explicit Apply.
- Built-in, Fun and My profiles categories show actual saved profile names, search, preview curves, rename/copy/delete, save and import. Imported profiles from v0.4 are preserved. Ten original presets, seven previously introduced Fun pack profiles, plus Air Detail and Game Focus; nineteen distinct bounded peak-filter profiles, all independent illustrative sound signatures (not true 3D, gaming localization, or vendor tuning).
- Device overview uses the original generated photorealistic EW300 DSP render modeled on reference photos; actual product may vary. Diagnostics exposes real readback, reversible test, conservative app limits (not hardware maxima), and a separate optional safe-range test. Backup and recovery are grouped.
- Hardened new-filter validation for frequency, gain, Q, type and reserved values at the low-level checks and before any new hardware write. Decreasing gain registers are written before increases, to avoid transient combined boosts above +3 dB when both source and target are within the envelope. Restore remains the exact captured snapshot.
- The optional range test validates up to six one-band candidate values within the current conservative app envelope, using the available positive-gain headroom of the pre-test profile. Each successful trial is read back, restored and read back again. If a failure occurs it attempts exact recovery only after a fresh snapshot and matching guards, otherwise keeps pending recovery. Hardware maximum, acoustic response, and persistence after unplug remain unknown. Pause playback, remove IEMs, keep the cable connected.
- JVM verification: 33 protocol assertions, 19 distinct valid presets, 15 profile/verification assertions, 1,605 boundary assertions (all pass; prior 5 lower-level gaps closed), 120 candidate/restore pairs and 400 simulated preset transitions checked for transient combined gain. No physical DAC connected to the build machine; new UI and safe-range hardware test remain to be verified on hardware.

Artwork: generated from EW300 DSP references from Headphone Zone and Audiophonics; no retailer photographs are bundled. Custom vector glyphs made for this app. Independent app, no manufacturer affiliation or endorsement.

## What's new in v0.4
- Material-inspired light and dark themes, with System default selectable in the top-right appearance menu. Custom thin outline symbols and generated flat IEM/DAC artwork. Artwork is illustrative rather than a product photograph.
- Fixed bottom navigation. Tune has a graphical five-band preview, individual frequency/gain/Q sliders and a collapsible precise editor. The Apply button remains visible on Tune. The Profiles page previews ten starter curves with miniature computed response shapes, plus import/export and user library.
- Device page shows read-only metric values only after successful USB read; confirms read, reversible test, exact apply/restore and recovery separately. Device status and preview status remain distinct.
- USB protocol and transport unchanged from v0.3; same conservative peak-filter limits, same preference namespace and signer. Switching theme preserves a valid draft across recreation but requires reading the device again to verify its current state.
- Verified compile, signed APK and unit suites; new UI and USB operation still require phone validation (no emulator/physical DAC in the build environment).

## What's new in v0.3
- Three sections: Tune, Profiles and Device, with a pinned Apply bar showing exactly why a write is available or blocked. The on-screen curve and preset selection never silently change the hardware.
- Ten preset cards and a quick picker; interactive five-band graph; current DAC and original-tuning comparison overlays. The amber dashed line is the original stored tuning; gray dashed is the last DAC readback. These are preview curves rather than acoustic measurements.
- Named local library (up to 30 valid profiles), preview, copy/import Studio-format profiles, and explicit local deletion. Original raw backup can be copied in Device; restore remains a separate confirmed operation.
- After a fresh successful test or applied readback, the app records the exact DAC identity, register snapshot and guard values locally. On the next read of the same matching state it can skip the reversible test. Unknown, changed or incomplete state requires a test again; no auto-apply on connect. The first v0.3 run may require one test; older releases did not store this proof.
- Device readback, one-band test and full apply were confirmed on a physical EW300 using earlier releases. The exact USB HID transport is unchanged. Protocol test suite (33), 10 unique preset curve checks, and profile/remembered-state suite (15) passed. New UI and on-device operation for v0.3 still need user verification.
- No firmware, persistent flash, automatic reconnect writes, EQ-switch or gain-register changes. Install as an update, not a fresh reinstall, to keep the old local backup.

## What's new in v0.2
- Ten distinct starter sound presets: Flat, Deep bass, Bass punch, Warm, V-shape, Vocals, Pop, Rock, Classical, Soft treble. The presets are not official Moondrop or SIMGOT tuning curves. They replace the preview filter set; Restore Original returns the captured hardware bytes.
- Five numbered draggable points, individual filter curves, a summed preview, dashed actual readback for comparison, selected-band Q slider, and editable numeric fields. Chart updates as presets/controls change, even before USB permission. Nothing is written until Apply and confirmation after the reversible hardware test passes; this avoids unsafe continuous register traffic.
- All 10 presets tested against the same write limits; existing 33 packet tests also pass. The physical DAC readback from v0.1 was confirmed on a physical EW300. Actual touch layout and hardware write verification for this update remain pending.

## Limits
- Writes only the band pair registers 0x26–0x2F using report 0x4B and documented framing; no EQ switch, global or digital gain, RESET, SAVE/flash or firmware upload. Gain/flags/firmware/enable are read-only. ACK and full correlated readback matter; no guaranteed persistence after unplug. If an operation is interrupted a recovery backup is retained instead of claiming success. Do not assume unplug restores tuning.
- Peak filters only, new edits 20–12000 stored Hz, -12…+3 dB, Q .2…5, total positive gain capped at +3 dB. Stored frequency is the raw register value, not independently measured acoustic frequency; some KT silicon designs filters at a different rate from playback. No unverified sampling-rate correction is applied. Plot illustrates the readback at a nominal 48kHz, not a calibrated frequency response.
- Uses no Android equalizer and no service running in the background. Does not modify media, firmware, output volume, DAC gain or headphone hardware.
- Source is licensed under Apache-2.0; see LICENSE and NOTICE in the repository root. The app is independent and not endorsed by SIMGOT or the Contour developer.

## Build and verification
Open this folder in Android Studio with SDK 35/JDK 17 and AGP 8.7.3; package is com.bk.ew300dac. Source has no third-party Android dependencies.
The attached APK was compiled using Android SDK 35/build tools 35.0.1, signed locally, and verified with apksigner. JVM tests in tests/ProtocolTest.java use the report's captured register values and cover strict response correlation, encode/decode, allowed register set, limits, restore comparison and invalid cases. No real physical DAC was connected to development environment; phone and audio testing are essential. Signature of independently built app will differ; uninstall the supplied prototype only if necessary after restoring/backing up the cable settings.

References:
- Actual Android device report: https://github.com/Chronosauros/contour/issues/100
- Contour source and license: https://github.com/Chronosauros/contour
- Android USB host docs: https://developer.android.com/develop/connectivity/usb/host
