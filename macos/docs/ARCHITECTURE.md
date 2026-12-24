# macOS architecture

## System EQ

Current device-specific Core Audio process tap (excludes Tonal) → private tap-only aggregate → preallocated stereo SPSC ring buffer → ten peaking biquads per channel → smoothed headroom/preamp and dry/wet comparison → bounded sample output → HAL output Audio Unit.

Engine.mm owns the Core Audio lifecycle and DSP. It does not change the default device or system volume or install a virtual audio driver. Stream format checks, route-change cleanup, buffer diagnostics and no-data timeout bound the prototype.

Combined nominal response plus a margin determines automatic headroom; an additional negative preamp is available. Smoothed RMS matching reduces only the louder path, and switching crossfades. Broad-band relative input/output energy metrics measure software sample changes independently of overall gain, not headphone acoustics.

## Direct USB DAC

USB output discovery → exact IOHID qualification → guarded snapshot read → explicitly initiated reversible test → draft → recovery backup → allowlisted register writes → per-register and full snapshot readback. System EQ must be disabled before hardware writes. No firmware updates or speculative writes.

## UI and storage

Tonal.swift is the shared observable model and profile catalog, StudioUI.swift is the responsive native UI, DACView.swift owns serialized hardware actions and presets, Engine.mm and DAC.mm are independent native engines, and the C headers expose the Swift bridge. Native output and appearance changes preserve local state. Preferences and user profiles remain local; hardware recovery files are stored on-device.

Apple references: [Core Audio taps](https://developer.apple.com/documentation/CoreAudio/capturing-system-audio-with-core-audio-taps), [tap mute behavior](https://developer.apple.com/documentation/coreaudio/catapmutebehavior). See [privacy](../../PRIVACY.md).
