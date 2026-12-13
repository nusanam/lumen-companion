# ADR 0002: universal_ble behind a BandTransport interface

Status: accepted. Date: 2026-12.

## Options
1. **flutter_blue_plus.** The most popular Flutter BLE plugin. Since v2 it uses the
   FlutterBluePlus License: free for personal, nonprofit and education use, but any
   for-profit use (including development and evaluation) needs a paid license.
2. **universal_ble** (navideck). BSD-3. iOS, Android, macOS, Windows, Linux, web.
   Supports iOS AccessorySetupKit (`requestDevice`), Apple background connection
   options, and Android `closeGattOnDetach`.
3. **flutter_reactive_ble.** BSD-3; check maintenance status before choosing.

## Decision
universal_ble, hidden behind `BandTransport` so it can be swapped. License risk
for a startup is a real cost; option 1 is fine if the company buys a license.
