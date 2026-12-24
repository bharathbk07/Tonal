# Architecture

Tonal uses a single native Java Android activity, Android USB Host APIs, local preferences, and no background service.

```mermaid
flowchart TD
    UI[MainActivity: Tune / Profiles / Device] --> P[Presets / ProfileStore]
    UI --> V[Protocol: validation / encoding / proof]
    UI --> H[Hardware: guarded USB transport]
    H --> V
    H --> USB[USB HID interface 3]
    USB --> DAC[EW300 DSP: five PEQ filters]
    UI --> Local[Local preferences: profiles / backups / proof]
```

| Module | Responsibility |
|---|---|
| MainActivity | Native UI, graph, USB permission, operation confirmations, persistent snapshots and recovery |
| Hardware | Specific-device identification, descriptor validation, transport, correlated responses and exact readback |
| Protocol | Framing, register allowlists, conversion, bounds, write ordering, snapshot comparison and range probes |
| Presets | Nineteen independent bounded PEQ profiles |
| ProfileStore | Versioned bounded serialization, import/export and validation |
| Symbols/resources | Original vector interface glyphs, device illustration and themes |

A selected profile is only a draft until explicit Apply. Initial verification and current snapshot guard writes. Before a mutation, the app records a recovery snapshot. Register values are changed only within the permitted filter range and verified per register and again on a full snapshot. Inconsistent state blocks further writing until read/recovery. Normal operation does not write firmware, global gain, EQ switch or persistent flash.
