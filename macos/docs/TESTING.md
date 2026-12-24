# macOS testing

```sh
cd macos
./build.sh
build/Tonal.app/Contents/MacOS/Tonal --selftest
build/Tonal.app/Contents/MacOS/Tonal --ui-check
```

- Numerical DSP tests cover stability, unity gain, separated/stacked/cancelled peaks, attenuation-only matching and relative-energy ratios. No audio is played or recorded.
- All 19 headphone and 19 speaker variants and eight M2 speaker profiles passed checks for bounds, distinctness, and automatic headroom. M2-specific eligibility is also tested.
- Hardware protocol tests verify bounded values, framing and refusal of prohibited writes.
- Seven native offscreen layout renders cover both modes and themes, and 1360×780, 1248×760, 1024×640, and 800×500 logical content sizes. Selection and Compare state checks pass; screenshots use synthetic data rather than recording a desktop or live audio.

| Physical acceptance | Evidence |
|---|---|
| Native Apple Silicon build/signature | Passed on MacBook Air M2 |
| System EQ listening | User accepted v0.5 after stronger preset tuning; Flat sounded normal |
| Mac EW300 readback | Verified on actual connected cable |
| Mac reversible write, apply, restoration | Not physically confirmed |
| Other DACs, Bluetooth, output compatibility, reconnect | Not comprehensively tested |
| Real acoustic response, measured perceptual match | Not established |
| Developer ID signing and notarization | Not performed |

For manual audio testing, keep volume low, compare Flat with Stop EQ, then compare an intentional preset with Compare original. Inspect relative tone metrics and underruns; broadband volume changes are not acoustic proof. For a physical DAC test, pause playback and remove IEMs, verify reversible write and exact restoration. Do not test unsupported hardware or bypass guards.
