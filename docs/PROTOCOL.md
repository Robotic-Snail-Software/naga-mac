# Protocol notes

Sources: **V** verified on a Naga 2014 by `probe/naga-probe.c` or a separate DPI test; **R** stated by the
[uchroma protocol reference](https://hyperb1iss.github.io/uchroma/reference/razer-protocol-reference.html), not tested here.

## Interfaces (V, from the USB descriptors)

| Interface | Protocol | Notes |
|---|---|---|
| 0 | Mouse | 5 buttons, wheel, 16-bit X/Y, and a 90-byte vendor feature report with no report ID |
| 1 | Keyboard | Report IDs 1 keyboard, 2 consumer, 3 system, 4 and 5 vendor-style input |
| 2 | Keyboard | Boot keyboard, 8-byte reports |

## Transport (V)

Control requests to the device, interface 0, without opening or seizing it:

- Send: `bmRequestType 0x21, bRequest 0x09, wValue 0x0300, wIndex 0`, 90 bytes
- Receive: `bmRequestType 0xA1, bRequest 0x01`, same value and index

The probe waits 50 ms before reading. R suggests 35 ms for Naga mice.

## Report

| Byte | Meaning |
|---|---|
| 0 | Status: 0 new, 1 busy, 2 ok, 3 failed, 4 timeout, 5 unsupported (R; 2 and 3 seen) |
| 1 | Transaction ID. `FF` and `3F` both work (V) |
| 2-3 | Remaining packets, big-endian (R) |
| 4 | Protocol type, 0 (R) |
| 5 | Argument size |
| 6, 7 | Command class, command ID. Bit 7 of the ID is set on the read commands used here |
| 8-87 | Arguments |
| 88 | XOR of bytes 2-87 (V, every reply). R gives 1-86, which does not match the replies |
| 89 | 0 |

## Reads (V)

Arguments are request, then reply. All replied with status 2 unless noted.

| Command | Query | Reply seen | Reading |
|---|---|---|---|
| `00/81` | firmware | `01 00` | Probably 1.0 |
| `00/82` | serial | 22 bytes | Not recorded |
| `00/84` | device mode | `00 00` | Normal (R) |
| `00/85` | polling rate | `02` | 500 Hz (R) |
| `04/85` | DPI, arg `01` or `00` | `07 08 07 08` after the arg | 1800 x 1800 as big-endian values; confirmed by the write test |
| `03/80` | LED state, args `01 led` | `01` for leds 01, 04, 05 | On |
| `03/82` | LED mode | `00`, `02`, `00` for leds 01, 04, 05 | Meaning not confirmed |
| `03/83` | LED brightness | `8A` for leds 01, 04, 05 | 138 of 255, if 255 is full |
| `03/81` | LED colour, led 05 | status 3 | Failed |

LED names per R: 01 scroll wheel, 04 logo, 05 backlight.
A status of 2 shows the command was accepted. It does not by itself show that an LED exists.

## Writes

`04/05` DPI (V): arguments `00, x hi, x lo, y hi, y lo, 00, 00`, size 7. Replied status 2, and `04/85` read the new value back with
argument `00` and `01`. Persistence over a power cycle is untested.

Listed by R, not sent: `00/04` device mode, `00/05` polling rate, `03/00`, `03/02`, `03/03` LED state, mode, brightness.
Firmware update and reset commands are out of scope and must never be sent.
