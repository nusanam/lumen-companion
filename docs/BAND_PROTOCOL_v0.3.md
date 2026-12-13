# Lumen Band → Phone: data packet format, v0.3

Author: Priya (firmware). Status: draft, matches firmware 0.3.x on the bench band.

The band streams sensor packets over a BLE notify characteristic (`LUMEN_DATA`, UUID in the GATT sheet). One notification carries one packet. The phone buffers packets while the cloud is unreachable and uploads them later.

All multi-byte fields are little-endian unless noted.

## Packet layout (20 bytes)

| Offset | Size | Field | Notes |
|---|---|---|---|
| 0 | 1 | magic | always `0xA5` |
| 1 | 1 | version | `0x03` for this format |
| 2 | 1 | type | `0x01` fetal heart rate, `0x02` fetal movement, `0x03` contraction |
| 3 | 1 | flags | bit 0: low signal quality. bit 1: maternal heart rate suspected (the FHR channel may be locked onto the mother's pulse). Other bits reserved, send 0 |
| 4 | 2 | seq | uint16, +1 per packet across all types, wraps |
| 6 | 4 | uptime_ms | uint32, milliseconds since the band booted |
| 10 | 8 | payload | depends on type, see below |
| 18 | 2 | crc | CRC-16/CCITT-FALSE over bytes 0 to 17 |

## Payloads

**0x01 fetal heart rate** (sent about once a second)

| Offset | Size | Field |
|---|---|---|
| 10 | 2 | bpm_x4 (uint16): beats per minute times 4. `0` means the band has no FHR lock |
| 12 | 1 | quality (uint8): 0 to 100 |
| 13 | 5 | reserved, 0 |

**0x02 fetal movement** (sent when the band detects movement)

| Offset | Size | Field |
|---|---|---|
| 10 | 1 | count (uint8): movements detected since the previous movement packet |
| 11 | 1 | max_intensity (uint8): 0 to 255 |
| 12 | 6 | reserved, 0 |

**0x03 contraction** (sent every 4 seconds)

| Offset | Size | Field |
|---|---|---|
| 10 | 2 | toco_x10 (uint16): uterine activity, 0.0 to 100.0, times 10 |
| 12 | 6 | reserved, 0 |

## Known behavior

- BLE can deliver a notification twice after a reconnect.
- Packets are never sent out of order by the band, but the phone may upload buffered chunks in any order.
- A capture from the bench band is in `docs/fixtures/bench-capture.hex` (one packet per line, hex).
