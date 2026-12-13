import 'dart:math';
import 'dart:typed_data';

import '../protocol/packet.dart';

/// Faults the simulator can inject. Each maps to "Known behavior" in the
/// protocol doc or to a hazard in docs/RISK.md.
class SimFaults {
  const SimFaults({
    this.dropRate = 0,
    this.corruptRate = 0,
    this.duplicateRate = 0,
    this.maternalHrFrom,
    this.maternalHrTo,
    this.rebootAtTick,
  });

  /// Packet built (seq consumed) but never delivered: creates a gap.
  final double dropRate;

  /// One byte flipped after the CRC was computed.
  final double corruptRate;

  /// Same notification delivered twice (BLE after reconnect).
  final double duplicateRate;

  /// Ticks during which FHR packets carry the maternal-HR-suspected flag.
  final int? maternalHrFrom;
  final int? maternalHrTo;

  /// Band reboots at this tick: seq and uptime restart from 0.
  final int? rebootAtTick;

  static const none = SimFaults();
}

/// Deterministic band simulator for v0.3. One tick = one second of band time.
/// Emits FHR every tick, contraction every 4 ticks, movement at random.
/// Traces: REQ-SIM-01, REQ-SIM-02.
class BandSimulator {
  BandSimulator({int seed = 42, this.faults = SimFaults.none, int startSeq = 0})
    : _rng = Random(seed),
      _seq = startSeq & 0xFFFF;

  final Random _rng;
  final SimFaults faults;
  int _seq;
  int _uptimeMs = 0;
  int _tick = 0;
  int _msIntoTick = 0;
  double _fhr = 140;

  /// Advance one tick and return the notifications the phone would receive.
  List<Uint8List> tick() {
    if (faults.rebootAtTick == _tick) {
      _seq = 0;
      _uptimeMs = 0;
    }
    final out = <Uint8List>[];
    _msIntoTick = 0;

    _fhr = (_fhr + (_rng.nextDouble() - 0.5) * 4).clamp(110, 160);
    final maternal =
        faults.maternalHrFrom != null &&
        _tick >= faults.maternalHrFrom! &&
        _tick <= (faults.maternalHrTo ?? faults.maternalHrFrom!);
    final bpm = maternal ? 82.0 : _fhr;
    out.addAll(
      _emit(
        PacketType.fetalHeartRate,
        _payload([...(_u16((bpm * 4).round())), 85]),
        flags: maternal ? 0x02 : 0,
      ),
    );

    if (_tick % 4 == 0) {
      final toco = (200 + _rng.nextInt(300));
      out.addAll(_emit(PacketType.contraction, _payload(_u16(toco))));
    }
    if (_rng.nextDouble() < 0.15) {
      out.addAll(
        _emit(
          PacketType.fetalMovement,
          _payload([1 + _rng.nextInt(3), 40 + _rng.nextInt(200)]),
        ),
      );
    }

    _tick++;
    _uptimeMs += 1000;
    return out;
  }

  List<Uint8List> run(int ticks) => [for (var i = 0; i < ticks; i++) ...tick()];

  List<Uint8List> _emit(PacketType type, Uint8List payload8, {int flags = 0}) {
    final pkt = encodePacket(
      type: type,
      seq: _seq,
      // Uptime is monotonic on a real band, so keep it monotonic here.
      uptimeMs: _uptimeMs + _msIntoTick,
      payload8: payload8,
      flags: flags,
    );
    _seq = (_seq + 1) & 0xFFFF;
    _msIntoTick += 250;

    if (_rng.nextDouble() < faults.dropRate) return const [];
    if (_rng.nextDouble() < faults.corruptRate) {
      pkt[10 + _rng.nextInt(8)] ^= 0xFF;
    }
    if (_rng.nextDouble() < faults.duplicateRate) {
      return [pkt, Uint8List.fromList(pkt)];
    }
    return [pkt];
  }

  static List<int> _u16(int v) => [v & 0xFF, (v >> 8) & 0xFF];

  static Uint8List _payload(List<int> head) {
    final p = Uint8List(8);
    p.setRange(0, head.length, head);
    return p;
  }
}
