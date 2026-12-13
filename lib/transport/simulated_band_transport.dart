import 'dart:async';
import 'dart:typed_data';

import 'band_simulator.dart';
import 'band_transport.dart';

/// Runs [BandSimulator] on a timer so the app works with no hardware.
/// This is the "phone app working against a band simulator" milestone.
class SimulatedBandTransport implements BandTransport {
  SimulatedBandTransport({
    SimFaults faults = SimFaults.none,
    this.tickInterval = const Duration(seconds: 1),
    int seed = 42,
  }) : _sim = BandSimulator(seed: seed, faults: faults);

  final BandSimulator _sim;
  final Duration tickInterval;
  final _link = StreamController<LinkState>.broadcast();
  final _notes = StreamController<Uint8List>.broadcast();
  Timer? _timer;

  @override
  String get label => 'Simulator';

  @override
  Stream<LinkState> get linkState => _link.stream;

  @override
  Stream<Uint8List> get notifications => _notes.stream;

  @override
  Future<void> connect() async {
    _link.add(LinkState.connecting);
    _link.add(LinkState.connected);
    _timer ??= Timer.periodic(tickInterval, (_) {
      for (final n in _sim.tick()) {
        _notes.add(n);
      }
    });
  }

  @override
  Future<void> disconnect() async {
    _timer?.cancel();
    _timer = null;
    _link.add(LinkState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _link.close();
    await _notes.close();
  }
}
