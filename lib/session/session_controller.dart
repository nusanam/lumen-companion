import 'dart:async';
import 'package:flutter/foundation.dart';

import '../protocol/packet.dart';
import '../transport/band_transport.dart';
import 'session_buffer.dart';

/// Wires a [BandTransport] to decoding and the [SessionBuffer], and exposes
/// display state for the UI.
class SessionController extends ChangeNotifier {
  SessionController(this.transport) {
    _subs.add(
      transport.linkState.listen((s) {
        link = s;
        notifyListeners();
      }),
    );
    _subs.add(transport.notifications.listen(_onNotification));
  }

  final BandTransport transport;
  final SessionBuffer buffer = SessionBuffer();
  final List<StreamSubscription<dynamic>> _subs = [];

  LinkState link = LinkState.disconnected;
  final Map<DecodeError, int> decodeFailures = {};
  FetalHeartRate? lastFhr;
  bool lastFhrMaternalSuspected = false;
  int movementCount = 0;
  Contraction? lastContraction;

  void _onNotification(Uint8List bytes) {
    switch (decodePacket(bytes)) {
      case DecodeFailure(:final error):
        decodeFailures.update(error, (n) => n + 1, ifAbsent: () => 1);
      case DecodeSuccess(:final packet):
        if (!buffer.add(packet)) break;
        switch (packet.payload) {
          case final FetalHeartRate fhr:
            lastFhr = fhr;
            lastFhrMaternalSuspected = packet.flags.maternalHeartRateSuspected;
          case final FetalMovement m:
            movementCount += m.count;
          case final Contraction c:
            lastContraction = c;
        }
    }
    notifyListeners();
  }

  /// REQ-PKT-05: what the UI is allowed to say about fetal heart rate.
  String get fhrDisplay {
    final fhr = lastFhr;
    if (fhr == null) return '--';
    if (lastFhrMaternalSuspected) return 'Checking signal';
    final bpm = fhr.bpm;
    return bpm == null ? 'No lock' : '${bpm.round()} bpm';
  }

  int get totalDecodeFailures => decodeFailures.values.fold(0, (a, b) => a + b);

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    transport.dispose();
    super.dispose();
  }
}
