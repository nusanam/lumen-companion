# SPEC: Lumen companion app (band → phone)

Status: v0.1 draft. Lumen is a **fictional** maternal wearable used for practice.
This is a portfolio project, not a medical device.

Every requirement has an ID. A requirement marked **Implemented** must have at
least one test whose name starts with its ID. `dart run tool/trace_check.dart`
enforces that in CI and writes `docs/TRACEABILITY.md`.

## 1. Scope

Phone app that receives v0.3 packets from the band over BLE (or from a
simulator), validates them, keeps a trustworthy session buffer, and shows the
parent a simple live view. Cloud upload is out of scope for v0.1 (see
`lumen-ingest` for the ingest side).

## 2. Requirements

| ID | Requirement | Status | Risk link |
|---|---|---|---|
| REQ-PKT-01 | Decode v0.3 packets (FHR, movement, contraction) per `docs/BAND_PROTOCOL_v0.3.md`. | Implemented | |
| REQ-PKT-02 | Reject any packet whose CRC-16/CCITT-FALSE does not match. | Implemented | HAZ-01 |
| REQ-PKT-03 | Reject wrong length, bad magic, unknown version or type without throwing. | Implemented | HAZ-01 |
| REQ-PKT-04 | Treat `bpm_x4 == 0` as "no lock", never as 0 bpm. | Implemented | HAZ-02 |
| REQ-PKT-05 | When the maternal-HR-suspected flag is set, never display that value as the baby's heart rate. | Implemented | HAZ-03 |
| REQ-PKT-06 | The encoder used by the simulator round-trips through the decoder. | Implemented | |
| REQ-SES-01 | Drop BLE re-deliveries (same seq) so no reading is stored twice. | Implemented | HAZ-04 |
| REQ-SES-02 | Unwrap the 16-bit seq across 65535 → 0. | Implemented | HAZ-04 |
| REQ-SES-03 | Record gaps in seq so the phone (and later the cloud) knows what is missing. | Implemented | HAZ-05 |
| REQ-SES-04 | A band reboot (uptime goes backwards) starts a new epoch, not a false gap or duplicate. | Implemented | HAZ-05 |
| REQ-SIM-01 | A deterministic band simulator emits valid v0.3 packets behind the same `BandTransport` interface as real BLE. | Implemented | |
| REQ-SIM-02 | The simulator can inject drop, corrupt, duplicate, maternal-HR and reboot faults. | Implemented | |
| REQ-UI-01 | The app shows live values from the simulator after Connect. | Implemented | |
| REQ-BLE-01 | Scan for the band by service UUID, connect, and subscribe to `LUMEN_DATA` notifications. | Draft (skeleton, no test yet) | |
| REQ-BLE-02 | Keep streaming with the app in the background (Android foreground service `connectedDevice`; iOS `bluetooth-central`). | Planned | HAZ-05 |
| REQ-BLE-03 | Pair with bonding/encryption (LE Secure Connections). On iOS 18+, use AccessorySetupKit so iOS 26 can relaunch the app. | Planned | HAZ-06 |
| REQ-BLE-04 | Reconnect with backoff and resume without losing buffered data. | Planned | HAZ-05 |
| REQ-HIL-01 | Run the same decode/session tests against a dev board (nRF52840 or ESP32) streaming v0.3 packets. | Planned | |

## 3. Open questions (ask firmware before building on them)

- **Q-1 CRC byte order.** The protocol doc says multi-byte fields are
  little-endian unless noted. Every CRC in `bench-capture.hex` is stored
  big-endian. The decoder follows the bench capture (`crcByteOrder`) until
  firmware confirms.
- **Q-2 Seq after reboot.** We assume seq restarts at 0 on boot. Confirm.
- **Q-3 GATT sheet.** Service and characteristic UUIDs are placeholders.

## 4. Out of scope for v0.1

Cloud upload, accounts, alerts, clinical interpretation of any value.
