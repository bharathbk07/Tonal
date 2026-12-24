# Testing

## Automated JVM tests

Run `bash scripts/test.sh` with a JDK. It compiles the standalone protocol, preset and profile classes and runs all five suites without Android hardware.

| Suite | v0.5 baseline |
|---|---|
| ProtocolTest | 33 packet/guard/validation assertions |
| PresetTest | 19 distinct valid presets |
| ProfileStoreTest | 15 serialization and remembered-state assertions |
| BoundaryAudit | 1,605 boundary assertions |
| RangeTest | 120 candidate/restore pairs, 400 simulated preset transitions |

These exercise known public packet fixtures and synthetic values. They do not prove firmware compatibility or acoustic response. Android compilation and APK signature validation are separate.

## Manual acceptance checklist (physical EW300 DSP)

- Verify exact product and descriptor; unknown devices rejected/read-only.
- Read five filters, firmware and guard values. Confirm no writes occur before approval.
- With playback paused and IEMs removed, run one-band test; compare original raw bytes after restoration.
- Preview without changes to DAC; apply a conservative preset after confirmation; verify exact readback.
- Restore original tuning and verify all guards/bytes.
- Optional bounded safe-range test: every candidate and exact restoration must pass. On failure stop and preserve backup.
- Check reconnect/readback persistence separately; do not assume persistence or automatically apply.
- Verify both themes, graph and controls, large text, profile import/export and empty/disconnected states.

Earlier versions passed physical reading, applying and reversible restoration; v0.5's new UI and range probe still require physical validation. Never describe simulated assertions as measured hardware limits.
