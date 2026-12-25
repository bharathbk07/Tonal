# macOS architecture

Tonal uses public Core Audio and IOKit APIs. There is no private Apple speaker tuning interface, third-party driver, cloud audio service or microphone capture.

## System EQ: Apple-first M2 speaker path

```mermaid
flowchart LR
    S["Application audio"] --> N{"EQ enabled on supported Mac14,2 speakers?"}
    N -- No / native compare --> A["Original macOS playback"]
    N -- Yes --> T["Private stereo process tap<br/>self excluded"]
    T --> G["Private aggregate<br/>physical speaker = main clock"]
    G --> D["Single duplex I/O callback<br/>bounded EQ + optional preamp<br/>linked sample-peak protection"]
    D --> O["macOS built-in speaker endpoint"]
    A --> O
    D -. "Format, route or sustained transport fault" .-> A
```

MacBook Air M2 13-inch (Mac14,2), a built-in speaker route without physical input streams, compatible 2-channel Float32 format and matched nominal rate/verified aggregate clock are required. The private aggregate includes the physical speaker output and the tap; both capture and rendering occur in a single callback. There is **no additional application replay queue** in this path. Zero app queue is not a claim of zero end-to-end latency.

Disabled EQ / Compare original releases the tap and restores direct output. The native half of comparison is not another captured signal. The existing Hear EQ action restarts processing on the verified device/rate; the engine never adjusts system output volume for comparison. Unsupported M2 speaker graph setup falls back to native, not the legacy split graph. The watchdog checks route and transport validity and retries cleanup if needed.

The EQ uses ten peaking biquads per channel, parameter crossfades, attenuation-only manual preamp and stereo-linked sample-peak guard. M2 effective bounds: −8/+1.5 dB per band, positive sum ≤+2 dB, Q 0.3–3 and no positive gain on bands centered below 120 Hz. Since v0.9.4 there is no unconditional fixed headroom cut; protection reacts to actual near-overload sample peaks. Peak estimates are digital, not acoustic, and are not ITU true-peak measurements.

## Other supported media outputs

Device-specific tap → private tap-only aggregate → stereo SPSC ring → ten biquads → attenuation-only preamp → sample-peak guard → optional dry/wet K-weighted comparison → separate HAL output Audio Unit. This existing external/headphone route remains separate from the M2 speaker graph. Bluetooth/USB/headphone routes need device-specific validation; no assertion that all routes preserve native spatial behavior.

Switching media outputs requires explicit user selection after validating the UID and stream inventory. Active system EQ is stopped first. Tonal excludes its private aggregate from the output selector, never sets device volume or microphone selection, and does not install a driver.

## Direct USB DAC

USB output discovery → exact IOHID qualification → guarded snapshot read → explicitly initiated reversible test → draft → recovery backup → allowlisted register writes → per-register and full snapshot readback. EW300 register framing and Dawn Pro 2's distinct firmware 1.5 peak-filter/Q2.30 protocol are independent of the software EQ. Read-only Custom EQ status and original/pending restoration are unchanged in v0.9.4. System EQ must be disabled, playback paused and IEMs removed before hardware writes. No firmware, mode, global-volume or flash writes.

## Model, UI and realtime performance

- `Tonal.swift`: profile catalog, route-specific bounded settings, saved local profiles and playback lifecycle.
- `Engine.mm`: Core Audio graphs, stereo processing, realtime counters and control-thread cleanup.
- `StudioUI.swift`: existing native responsive user interface, now with single-transaction graph drags, precomputed response coefficients, equivalent-view caching and profile identity isolated from fast meter redraws.
- `DAC.mm` and `DACView.swift`: independent local USB hardware protocol and model (unchanged).
- `Engine.h`, `DAC.h`: Swift C bridge.
- `bench/parameter-edit.mm`: synthetic setter microbenchmark.

M2 control transactions use a bounded parameter setter instead of scanning the entire response for each edit. The model coalesces preference writes; UI and background status must not block the audio callback. Parameters are bridged using atomic values/revisions. Input/output frame counts, buffer errors and relative spectral metrics contain no recorded audio. Neither frame alignment nor a digital response alone proves acoustic preference.

References: [Apple Core Audio process taps](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps), [aggregate device clocks](https://developer.apple.com/documentation/coreaudio/audiohardwareaggregatedevice), [audio performance and Instruments](https://developer.apple.com/documentation/audiotoolbox/analyzing-audio-performance-with-instruments), [MacBook Air M2 specifications](https://support.apple.com/en-us/111867), [privacy](../../PRIVACY.md).
