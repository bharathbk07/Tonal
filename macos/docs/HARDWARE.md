# macOS hardware adapter

Core Audio detects USB DAC outputs. Vendor hardware EQ is implemented only for the exact supported SIMGOT EW300 DSP: VID 31B2, PID 0111, revision 0101, matching product name, stable device identity and complete reference IOHID descriptor. The Mac adapter opens the HID device non-exclusively and correlates replies by report, operation and register. [Shared reference and framing](../../docs/HARDWARE_PROTOCOL.md).

Reads retrieve five peak filters and control, firmware, DAC gain and guard flags. Writes require supported enabled EQ, observed firmware guard, non-positive digital gain, bounded peak-only settings and successful reversible test of the current snapshot. Conservative new settings use 20–12,000 stored Hz, −12 to +3 dB per band, Q 0.2–5, and combined positive gains of at most +3 dB.

Only 0x26–0x2F can be written. Gain decreases precede increases. Recovery is persisted before writing; each changed register and the complete state are reread. Recovery requires matching exact identity and guards. A failed verification blocks further writes until addressed.

Read-only Mac EW300 communication passed. Mac writes, reconnect persistence and physical limits remain unverified. Never test while listening; unsupported devices are discovery-only. No firmware, flash, global gain, EQ switch or sample-rate writes are supplied.
