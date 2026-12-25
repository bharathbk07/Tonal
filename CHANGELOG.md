# Changelog

## macOS v0.9.4 — 2026-12-26

- Preserve ordinary-level gain on the M2 speaker path; react only to actual sample-peak overload instead of applying unconditional fixed EQ reduction.
- Optimize EQ parameter submission, profile rendering, graph calculations and debounced preference writes; isolate profile list updates from meter changes.
- More expressive bounded M2 tuning, an attenuation-only EQ Check preset, and prevention of selecting the private aggregate as output.
- Verify audible EQ with the user, preserve the existing visual design and external DAC implementation.
- [Full release notes, tests and limitations](macos/docs/RELEASE_v0.9.4.md).

## macOS v0.9.3 — 2026-12-25

- Introduce a single-clock private aggregate for MacBook Air M2 (Mac14,2) output-only built-in speakers, avoiding the separate app replay queue.
- Native comparison releases interception; route, format and transport errors return to native audio.
- Add Apple Gentle trial tuning; validate flat reference with equal input/output counts in a 15-second physical speaker test.
- Retain legacy stereo output path for other compatible devices and unchanged USB DAC support.

## macOS v0.9.2 — 2026-12-24

- Detect actual Dawn Pro 2 Custom EQ vs Normal bypass mode separately from stored slot.
- First Test & apply automatically performs a reversible write/restore followed by the validated draft write only if the test passes.
- Real Dawn Pro 2 firmware 1.5 attenuation write, readback and exact original restoration verified.

## macOS v0.9.1

- Preserve stable vendor tuning outside the new-edit limits; provide safe draft, attenuation-only pre-gain and local original/pending recovery.

## macOS v0.9

- Select system media output directly from sidebar, compact menu or menu bar; stale identity guards and safe EQ stop.

## macOS v0.8

- Transparent Flat path, stereo-linked sample-peak protection, K-weighted comparison, parameter crossfade and Air M2 Natural profile.

## macOS v0.7

- Native offline Dawn Pro 2 USB HID detection and eight-band peak EQ with exact local readback.

## macOS v0.6 — 2026-12-24

- Added eight model-specific MacBook Air M2 speaker profiles, app icon and installation guide.
- Published macOS SwiftUI and Objective-C++ source in the same Tonal repository.

## macOS v0.5
- Stronger speaker/headphone presets and relative rendered spectral diagnostics.

## macOS v0.4
- Output-aware software presets.

## macOS v0.3
- Adaptive light/dark UI, peak-based headroom, smoothed level-matched comparison.

## macOS v0.2
- USB discovery, guarded EW300 direct hardware EQ and recovery.

## macOS v0.1
- System-wide stereo Core Audio EQ with ten filters and 19 presets.

## Android v0.5 — 2026-12-24

- Renamed launcher to Tonal; adaptive IEM artwork icon.
- Refined native UI, light/dark/system themes, custom thin icons, auto-ranging interactive EQ graph.
- 19 built-in presets with Air Detail and Game Focus; built-in, fun and saved profiles categories; search and preview.
- Added conservative optional range probes with exact restoration and recovery.
- Hardened low-level filter validation, ordered gain-decrease writes and expanded boundary tests.
- Retained USB identity, package name and local profile/backup compatibility.

## Android v0.4
- Native light and dark themes, hardware/device overview, improved graphical editing and profile library.

## Android v0.3
- Tune, Profiles and Device views; remembered exact-device verification and saved profiles; explicit apply/recovery.

## Android v0.2
- Five-point interactive graph, ten starter presets, individual filters and numeric edit controls.

## Android v0.1
- Early device identification and USB HID proof-of-concept.

See [macOS v0.9.4 release notes](macos/docs/RELEASE_v0.9.4.md) and [Android release history](docs/RELEASE_HISTORY.md) for platform-specific details.
