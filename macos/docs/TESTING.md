# macOS testing (v0.9.4)

```sh
cd macos
./build.sh
build/Tonal.app/Contents/MacOS/Tonal --selftest
build/Tonal.app/Contents/MacOS/Tonal --ui-check
```

## Offline evidence

| Check | Result |
|---|---|
| Original filter stability, separated/stacked/cancelled responses | Passed |
| Original exact flat test | 64/64 Float32 samples bit-identical |
| Original ordinary-level +3 dB, stereo-linked protection | Passed (legacy path) |
| Split reference simulation | 60 s at 44.1/96 kHz; 30 min at 48 kHz (86,400,000 stereo frames); exact outputs, zero steady-state drops |
| Burst/jitter simulation | 3,072,000 stereo frames preserved; bounded queue |
| Duplex reference simulation | 60 s at each 44.1/48/96 kHz, all planar/interleaved layout combinations; exact samples, no app-level queue |
| Faults | Starvation, overflow, backlog, buffer layout, nonfinite PCM, frame mismatch and clock jump detection |
| M2 enhancement | −6 dB diagnostic cut and +1.5 dB ordinary-level boost, no unconditional global cut; sample-peak guard near full scale; stereo ratio preserved |
| Profiles | 19 headphone, 19 generic speaker variants, eleven M2 presets and hardware protocol fixtures |
| Responsive profile path | 300 synthetic model profile switches; p95 11 µs on test Mac |
| Native UI | Eleven offscreen layouts including system EQ, DAC and profiles in light/dark/compact sizes; no live screen or audio recording |

All durations above for tone/transport loops are **simulated**, not wall-clock physical playback. The numeric tests verify digital samples and safety paths, not acoustic quality.

## Physical and user acceptance evidence

| Check | Status |
|---|---|
| Apple Silicon build and ad-hoc signing | Passed on Mac14,2 |
| Flat single-clock speaker reference (15 s, 48 kHz) | 719,872 captured / 719,872 rendered frames; no detected errors or clock discontinuities; cleanup passed |
| Native comparison preference | Listener reported the flat duplex reference sounded the same as native |
| Enhanced sound | Listener reported audible EQ difference after v0.9.4; not evidence that enhanced sound is preferred to Apple Native |
| Profile navigation/selection | Verified in installed v0.9.4 with EQ off |
| Dawn Pro 2 firmware 1.5 custom status, reversible attenuation write, exact readback/restore | Verified previously in v0.9.2 on connected supported hardware |
| EW300 read on Mac | Verified previously; Mac write/recovery not comprehensively tested |
| Other DACs, Bluetooth/USB/headphones, all sample rates/OS releases, Dolby Atmos/Spatial Audio | Not comprehensively tested on hardware |
| Acoustic calibration or objective acoustic improvement | Not established |
| Extended physical single-clock stability | Pending |
| Developer ID signing/notarization | Not performed |

## Reproduce the M2 parameter-update microbenchmark

```sh
cd macos
mkdir -p build
clang++ -std=c++17 -fobjc-arc -O2 -mmacosx-version-min=14.2 -I. \
  -DFAST_M2 Engine.mm bench/parameter-edit.mm \
  -framework Foundation -framework CoreAudio -framework AudioUnit -framework AudioToolbox \
  -o build/parameter-edit-bench
./build/parameter-edit-bench
```

600 synthetic parameter submissions on the same M2 during development:
- v0.9.3 generic setter: p50 189.2 µs; p95 265.1 µs.
- v0.9.4 new M2-specific setter: p50 and p95 approximately 0.1 µs.
- 300 synthetic model profile switches: p50 10 µs; p95 11 µs.

These are development microbenchmarks, not app-wide speedups, actual I/O latency or user-interaction timing. The old result was obtained on the previous source before changing the setter. Results vary. The current build also caches graph calculations and coalesces preference writes.

## Manual acceptance

Keep playback at low comfortable volume and stop other audio interception apps. Use familiar authorized local playback, select Flat at zero preamp, and compare on the same speaker at unchanged volume against Stop EQ/native. Verify frames and EQ delta in the dashboard. As a diagnostic, select EQ Check · Mid Cut (−6 dB at 1 kHz); compare briefly and then switch to a normal profile. Different sound alone is not proof of better sound. Stop if the result is uncomfortable or a route fails. For hardware actions, pause playback and remove IEMs and run only the guarded reversible write/readback sequence.

Read-only diagnostics: `--output-check` tests invalid/stale/current routing guards; `--dawn-read` reads eligible connected Dawn state. Keep private identifiers, recovery files and audio content out of public reports. The independent hardware source remains unchanged.
