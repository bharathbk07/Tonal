# Privacy policy

Tonal processes and stores settings locally, with no accounts, analytics, advertising, cloud sync or backend integrations.

## Android v0.5

The manifest requests USB host support but declares no internet, recording, location, account or analytics permission. After Android grants USB access, the device identity (including serial when available), firmware, read-only gain, flags and PEQ register values support compatibility and safe verification. Local app preferences hold profiles, settings and original/pending backups. Android backup is disabled.

## macOS v0.9.2

System EQ uses a private Core Audio tap to process outgoing audio in memory, excluding Tonal's own playback. macOS system-audio capture permission is required. No microphone, audio recording files or internet transmission are used. Numeric input/output energy and relative tone metrics are locally calculated; audio is not saved.

Core Audio output names, local UID, transport and sample rate are detected; an explicit user selection can set the default media output. Supported USB DAC identity, firmware, mode status and stored PEQ readback support hardware safety checks. The Dawn Pro 2 driver communicates directly over local HID without a browser, account or vendor service. User settings and profiles remain in local preferences; recovery snapshots remain local application data.

Exports and diagnostic copies on either platform are user-initiated and may become visible to selected apps or the clipboard. Do not publicly share USB serial numbers, credentials, or private backups.

Clearing application data removes local state but does not restore stored EQ settings. Restore original tuning and export profiles first. This policy describes Tonal, not the independent policies of macOS, Android or GitHub.
