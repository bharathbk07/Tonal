# Hardware protocol

This independent implementation derives its framing and device identification from [Contour](https://github.com/Chronosauros/contour), specifically [report #100](https://github.com/Chronosauros/contour/issues/100). It is not a manufacturer protocol specification.

## Exact supported identity

- USB VID 0x31B2, PID 0x0111, product name SIMGOT EW300 DSP.
- USB HID interface 3, class 3, subclass 0, alternate setting 0; two interrupt endpoints 0x82 IN and 0x02 OUT, both 16-byte max packets.
- The complete report descriptor must match the reference implemented in Protocol.DESC.
- Writing additionally requires descriptor revision 0x0101, firmware string beginning 1.0., enabled EQ, non-positive digital gain and recognized peak filters.

The USB audio interfaces are never claimed.

## Registers and payload

Report 0x4B, read operation 0x52, write operation 0x57. Frames are 11 bytes. Each PEQ band spans two sequential registers, beginning at 0x26; the write allowlist ends at 0x2F. Each filter is eight bytes: signed gain (tenths of dB, little endian), stored Hz (unsigned little endian), Q (thousandths, little endian), type and reserved byte. New writes use only peak type 0 and reserved 0. Control 0x24, digital gain 0x66, flags 0x01 and firmware 0x04 remain read-only. For implementation specifics see Protocol.java and Hardware.java.

## Safety and limits

New writes require five valid bands, stored frequency 20–12000 Hz, gain −12 to +3 dB, Q 0.2–5, sum of positive gains ≤ +3 dB. Gain decreases take precedence over increases. Restoration uses an exact recorded eligible snapshot, not an approximation. Readback checks the changed register and the complete snapshot and guard fields.

The optional safe-range test tries at most six bounded single-band candidates, restoring and verifying the original state after each. It is not a test of physical maxima. Unrecognized devices remain read-only or are rejected; no firmware, save/flash, global gain or EQ-switch writes are implemented.

Stored frequency may not correspond to a measured acoustic frequency; the graph is nominal at 48 kHz. Persistence after unplugging, additional filter types, sample rate scaling and spatial audio capabilities are unverified. Do not send speculative USB commands or infer support on other devices.
