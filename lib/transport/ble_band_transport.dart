import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

import 'band_transport.dart';

/// Real BLE transport (universal_ble, BSD-3). See docs/adr/0002-ble-library.md.
///
/// Status: SKELETON. Scans, connects, and subscribes to LUMEN_DATA. Not yet
/// done (each is an open REQ in SPEC.md):
///  - bonding / secure pairing (REQ-BLE-03)
///  - Android foreground service (connectedDevice) for background streaming
///  - iOS: AccessorySetupKit pairing, needed for relaunch on iOS 26 (TN3115)
///  - MTU negotiation and reconnect backoff
class BleBandTransport implements BandTransport {
  BleBandTransport({
    required this.serviceUuid,
    required this.dataCharUuid,
    this.namePrefix = 'LUMEN',
  });

  // Placeholders until the GATT sheet exists. Generate real 128-bit UUIDs.
  final String serviceUuid;
  final String dataCharUuid;
  final String namePrefix;

  final _link = StreamController<LinkState>.broadcast();
  final _notes = StreamController<Uint8List>.broadcast();
  BleDevice? _device;
  StreamSubscription<BleDevice>? _scanSub;
  StreamSubscription<bool>? _connSub;
  StreamSubscription<Uint8List>? _valueSub;

  @override
  String get label => 'Real band (BLE)';

  @override
  Stream<LinkState> get linkState => _link.stream;

  @override
  Stream<Uint8List> get notifications => _notes.stream;

  @override
  Future<void> connect() async {
    _link.add(LinkState.connecting);
    await UniversalBle.requestPermissions();

    final found = Completer<BleDevice>();
    _scanSub = UniversalBle.scanStream.listen((d) {
      if (!found.isCompleted) found.complete(d);
    });
    await UniversalBle.startScan(
      scanFilter: ScanFilter(
        withServices: [serviceUuid],
        withNamePrefix: [namePrefix],
      ),
    );
    final device = await found.future.timeout(const Duration(seconds: 15));
    await UniversalBle.stopScan();
    await _scanSub?.cancel();

    _device = device;
    _connSub = device.connectionStream.listen(
      (up) => _link.add(up ? LinkState.connected : LinkState.disconnected),
    );
    await device.connect();
    final ch = await device.getCharacteristic(
      dataCharUuid,
      service: serviceUuid,
    );
    _valueSub = ch.onValueReceived.listen(_notes.add);
    await ch.notifications.subscribe();
  }

  @override
  Future<void> disconnect() async {
    await _valueSub?.cancel();
    await _device?.disconnect();
    _link.add(LinkState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _connSub?.cancel();
    await _link.close();
    await _notes.close();
  }
}
