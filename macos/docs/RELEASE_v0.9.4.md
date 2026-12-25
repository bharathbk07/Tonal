# Tonal macOS v0.9.4 — Apple-first sound and responsiveness

**Source release · 26 December 2026 (IST) · Android remains v0.5.**

The macOS update introduces a validated single-clock audio reference path for the 13-inch MacBook Air M2 (Mac14,2), restores genuine Apple-native A/B comparison, avoids unnecessary broadband attenuation, and makes editing and selecting profiles more responsive. The existing visual design and direct USB DAC protocol implementation are retained.

## Highlights

- **Apple Native:** disabled EQ and Compare original release the tap on supported M2 speakers. The original macOS path is not a captured dry replay. Hear EQ restarts the supported graph.
- **Single-clock stereo:** private tap and speaker-clock aggregate with one duplex callback. No separate application replay queue. Unsupported format, invalid output, actual fault or repeated timeline discontinuities restore native audio; cleanup problems are reported and retried.
- **Volume preservation:** normal-level input no longer receives a mandatory boost-headroom cut. Manual negative preamp still works; stereo-linked sample-peak protection acts on actual overload. No automatic master-volume increase, speaker hardware writes or continuous level normalization in this path.
- **Speaker tuning:** M2 limits −8/+1.5 dB, positive total ≤+2 dB, Q 0.3–3 and no positive boosts centered below 120 Hz. Apple Gentle is a conservative exploratory profile; EQ Check · Mid Cut is for diagnosis only, not daily listening.
- **Responsiveness:** fast M2 parameter setter, precomputed graph coefficients, one profile transaction per drag, fewer redundant view updates, debounced preference writes and isolated profile list identity. Private aggregate excluded from the selectable output list.
- **Compatibility:** existing external stereo path and native EW300/Dawn Pro 2 direct hardware implementation retained. The newer M2-specific selection uses its own local settings key; older saved profiles remain local and are not overwritten by the release.

## Verification and caveats

- Full Mac arm64 build, ad-hoc signature verification, DSP, device protocol, transport and eleven offscreen UI-layout tests passed.
- In a 15-second physical M2 flat reference test, 719,872 input and output frames matched in count, with zero detected transport faults/clock discontinuities and native resource cleanup. A listener reported the flat route sounded the same as native.
- v0.9.4 in-memory processing validated −6 dB diagnostic response, +1.5 dB intended ordinary-level boost without a master cut, and sample-peak protection near full scale. The listener confirmed hearing an EQ difference; a subjective improvement over Apple Native is not yet established.
- A 30-minute simulated 48 kHz test preserved 86.4 million stereo frames. Other sample rates/layouts and jitter/fault cases were simulated, not physical long-run validation.
- 600-edit parameter microbenchmark on M2: old generic setter p95 265.1 µs, updated speaker setter approximately 0.1 µs. 300 synthetic model profile switches p95 11 µs. These are microbenchmarks only, not app-wide performance guarantees.

No claim is made of acoustic calibration, a true-peak limiter, preserving all spatial/multichannel rendering, universal output support or hardware/firmware changes. The actual Apple speaker tuning is not modified. Respect comfortable listening levels; keep system EQ off when performing explicit hardware DAC writes.

## Build / update

Apple Silicon, macOS 14.2+ APIs and Apple Command Line Tools:

```sh
cd macos
./build.sh
```

Stop current EQ, quit the old app, and copy the resulting locally signed app into Applications. Keep only one launchable Tonal app; older compiled backups can be archived outside the launcher. Start with EQ disabled. This is a **source-only** experimental release, not a notarized installer.

[macOS README](../README.md) · [Architecture](ARCHITECTURE.md) · [Build/installation](BUILD.md) · [Testing/benchmark](TESTING.md) · [Hardware](HARDWARE.md) · [Changelog](../../CHANGELOG.md) · [Privacy](../../PRIVACY.md) · [Security](../../SECURITY.md)

Thank you to the upstream open-source and documentation contributors listed in [acknowledgements](../README.md#acknowledgements). No private device state, listening-trial profiles, recovery snapshots or personal audio are included.
