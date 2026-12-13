import 'dart:typed_data';

enum LinkState { disconnected, connecting, connected }

/// The seam between the app and "a band". The UI and session logic only see
/// this, so the simulator and real BLE are swappable, and HIL tests can plug in
/// a dev board later. Traces: REQ-SIM-01.
abstract interface class BandTransport {
  String get label;
  Stream<LinkState> get linkState;

  /// One element per BLE notification (one v0.3 packet, possibly corrupt).
  Stream<Uint8List> get notifications;

  Future<void> connect();
  Future<void> disconnect();
  Future<void> dispose();
}
