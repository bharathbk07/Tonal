# macOS architecture

## System EQ

Current device-specific Core Audio process tap (excludes Tonal) → private tap-only aggregate → preallocated stereo SPSC ring buffer → ten peaking biquads per channel → explicit preamp, parameter crossfade and stereo-linked peak guard → K-weighted dry/wet comparison → stereo sample output → HAL output Audio Unit.

Engine.mm owns the Core Audio lifecycle and DSP. A user selection can set the Core Audio default media output only after validating the live device UID and output streams. Active EQ stops before switching; it does not set volume, mute, alert output, microphone, or install a driver. Stream format checks, route-change cleanup, buffer diagnostics and no-data timeout bound the prototype.

Combined nominal peak response estimates potential headroom; live protection is stereo-linked sample-peak attenuation with a smooth release, not constant pre-attenuation. Flat at zero preamp passes finite samples unchanged after startup. Parameter updates crossfade over 30 ms. Short-window K-weighted energy matching reduces only the louder comparison path, not integrated LUFS or true-peak metering. Broad-band relative input/output energy metrics measure software sample changes independently of overall gain, not headphone acoustics.

## Direct USB DAC

USB output discovery → exact IOHID qualification → guarded snapshot read → explicitly initiated reversible test → draft → recovery backup → allowlisted register writes → per-register and full snapshot readback. The EW300 uses register framing; the Dawn Pro 2 has a separate exact HID identity, fixed 96 kHz Q2.30 peaking-filter coefficients and firmware 1.5 read-only Custom EQ status word. Dawn changes peak filters and attenuation-only pre-gain, with original/pending raw snapshots and first-apply reversible validation. System EQ must be disabled before hardware writes. No firmware, mode, global-volume or flash writes.

## UI and storage

Tonal.swift is the shared observable model and profile catalog, StudioUI.swift is the responsive native UI, DACView.swift owns serialized hardware actions and presets, Engine.mm and DAC.mm are independent native engines, and the C headers expose the Swift bridge. Native output and appearance changes preserve local state. The sidebar and menu-bar output picker share the same local model. Preferences and user profiles remain local; hardware recovery files are stored on-device.

Apple references: [Core Audio taps](https://developer.apple.com/documentation/CoreAudio/capturing-system-audio-with-core-audio-taps), [tap mute behavior](https://developer.apple.com/documentation/coreaudio/catapmutebehavior). See [privacy](../../PRIVACY.md).
