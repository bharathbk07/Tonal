# macOS hardware adapter

Core Audio detects USB DAC outputs. Tonal qualifies exact device-specific HID interfaces; generic USB audio outputs alone do not qualify for hardware writes.

## SIMGOT EW300 DSP

Vendor hardware EQ is implemented for the exact supported SIMGOT EW300 DSP: VID 31B2, PID 0111, revision 0101, matching product name, stable device identity and complete reference IOHID descriptor. The Mac adapter opens the HID device non-exclusively and correlates replies by report, operation and register. [Shared reference and framing](../../docs/HARDWARE_PROTOCOL.md).

Reads retrieve five peak filters and control, firmware, DAC gain and guard flags. Writes require supported enabled EQ, observed firmware guard, non-positive digital gain, bounded peak-only settings and successful reversible test of the current snapshot. Conservative new settings use 20–12,000 stored Hz, −12 to +3 dB per band, Q 0.2–5, and combined positive gains of at most +3 dB.

Only 0x26–0x2F can be written. Gain decreases precede increases. Recovery is persisted before writing; each changed register and the complete state are reread. Recovery requires matching exact identity and guards. A failed verification blocks further writes until addressed.

Read-only Mac EW300 communication passed. Mac EW300 writes, reconnect persistence and physical limits remain unverified.

## MOONDROP Dawn Pro 2 (macOS only)

- USB VID:PID `35D8:011D`, product DAWN PRO2, manufacturer MOONDROP, exact revision and report descriptor; unique matching interface and stable serial required.
- Eight 96 kHz Q2.30 peaking filters, 64-byte HID reports; read firmware, stored profile, pre-gain, volume offset, and exact coefficient/parameter payloads.
- Firmware 1.5 is required for hardware edits. A documented fixed read-only mode word distinguishes actual Normal (8) from Custom (9); stored profile 9 alone is insufficient. First apply requires Custom mode. Physical mode switch is manual.
- Original vendor settings may be outside new-edit limits if stable and exactly restorable. New peak edits are restricted to 20–20,000 Hz, −12…+3 dB, Q 0.25–5, signed Q2.30 coefficient range and stable quantized filter poles. Total positive boost must fit both +3 dB and draft pre-gain headroom. New pre-gain is attenuation-only and may not exceed current pre-gain. The original saved level may be restored only with its matching snapshot.
- Local original and pending backups store exact coefficient and metadata bytes plus device identity and guards. Lower gains first; each changed payload and complete state must match on readback. First apply performs reversible attenuation and exact restoration; failure retains the pending recovery and blocks normal writes.
- Physical firmware 1.5 read, custom-mode read, reversible attenuation write and exact restoration passed. Other firmware, independent pre-gain writes, arbitrary curves and unplug/reconnect persistence are not verified.

References: [official Moondrop tuning tool](https://hub.moondroplab.tech/) and [MiyukiVigil/Hub Moon protocol analysis](https://github.com/MiyukiVigil/Hub_Moon/blob/main/moondrop_hub_reverse_engineering.md). No vendor JavaScript or third-party runtime is bundled. No browser, cloud API or external device information is needed.

Never test while listening; unsupported devices are discovery-only. No firmware, flash, global volume, EQ-mode or sample-rate writes are supplied.
