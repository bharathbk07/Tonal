# macOS testing

```sh
cd macos
./build.sh
build/Tonal.app/Contents/MacOS/Tonal --selftest
build/Tonal.app/Contents/MacOS/Tonal --ui-check
```

- Numerical DSP tests cover stability, separated/stacked/cancelled peaks, exact unity render (64/64 Float32 test samples), +3 dB intended ordinary-level response without constant attenuation, linked sample-peak protection, preserved stereo ratio, K-weighting coefficients and relative-energy ratios. No audio is played or recorded.
- All 19 headphone and 19 speaker variants and nine M2 speaker profiles passed checks for bounds, distinctness, and estimated potential headroom. M2-specific eligibility is also tested.
- Hardware protocol tests verify EW300 and Dawn frame/identity checks, wider restorable baseline versus bounded edits, Q2.30 stability and refusal of prohibited EW300 commands. They are not a substitute for physical testing.
- Nine native offscreen layout renders cover both modes and themes, including Dawn light wide and dark compact, plus 1360×780, 1248×760, 1024×640, 900×640 and 800×500 logical sizes. Selection and Compare state checks pass; screenshots use synthetic data rather than recording a desktop or live audio.

| Physical acceptance | Evidence |
|---|---|
| Native Apple Silicon build/signature | Passed on MacBook Air M2 |
| System EQ listening | User accepted v0.5 after stronger preset tuning; Flat sounded normal |
| Mac EW300 readback | Verified on actual connected cable |
| Dawn Pro 2 firmware 1.5 read, mode detection, reversible attenuation write, exact restore | Passed in installed v0.9.2 on a real DAC with Custom EQ active, playback paused and IEMs removed |
| Mac EW300 write and Dawn arbitrary Apply/pre-gain/interrupted recovery | Not comprehensively verified |
| Output inventory and guard checks | Built-in speakers and Dawn Pro 2 recognized; invalid ID/stale UID rejected and current-output no-op passed |
| Other DACs, Bluetooth, output compatibility, reconnect | Not comprehensively tested |
| Real acoustic response, measured perceptual match | Not established |
| Developer ID signing and notarization | Not performed |

Read-only diagnostic commands: `build/Tonal.app/Contents/MacOS/Tonal --dawn-read` (connected supported DAC only) and `--output-check` (invalid/stale/current guards, no output switch). Keep serials, UID details and original tuning private.

For manual audio testing, keep volume low, compare Flat with Stop EQ, then compare an intentional preset with Compare original. Inspect relative tone metrics and underruns; broadband volume changes are not acoustic proof. For a physical DAC test, pause playback and remove IEMs, verify reversible write and exact restoration. Do not test unsupported hardware or bypass guards.
