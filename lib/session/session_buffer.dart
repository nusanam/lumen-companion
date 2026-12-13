import '../protocol/packet.dart';

/// Holds one monitoring session on the phone: drops BLE duplicates, unwraps
/// the 16-bit seq, reports gaps, and detects a band reboot.
/// This is the phone's offline buffer: the cloud upload (later) drains it.
///
/// Traces: REQ-SES-01 (dedupe), REQ-SES-02 (seq wrap), REQ-SES-03 (gaps),
/// REQ-SES-04 (reboot = new epoch).
class SessionBuffer {
  final List<BufferedPacket> _packets = [];
  final Set<int> _seen = {};
  final List<SeqGap> _gaps = [];

  int _epoch = 0;
  int? _lastSeq; // raw 16-bit
  int? _lastUnwrapped;
  int? _lastUptimeMs;
  int duplicatesDropped = 0;

  List<BufferedPacket> get packets => List.unmodifiable(_packets);
  List<SeqGap> get gaps => List.unmodifiable(_gaps);
  int get epoch => _epoch;

  /// Returns true if the packet was stored, false if it was a duplicate.
  bool add(BandPacket p) {
    // REQ-SES-04: uptime going backwards means the band rebooted and seq
    // restarted. Start a new epoch instead of calling it a duplicate or gap.
    if (_lastUptimeMs != null && p.uptimeMs < _lastUptimeMs!) {
      _epoch++;
      _lastSeq = null;
      _lastUnwrapped = null;
    }

    final int unwrapped;
    if (_lastSeq == null) {
      unwrapped = p.seq;
    } else {
      final delta = (p.seq - _lastSeq!) & 0xFFFF;
      if (delta == 0 || delta >= 0x8000) {
        // Same seq, or "behind" us. The band never sends out of order, so
        // this is a BLE re-delivery after reconnect. REQ-SES-01.
        duplicatesDropped++;
        return false;
      }
      unwrapped = _lastUnwrapped! + delta;
      if (delta > 1) {
        _gaps.add(
          SeqGap(
            epoch: _epoch,
            fromUnwrapped: _lastUnwrapped! + 1,
            toUnwrapped: unwrapped - 1,
          ),
        );
      }
    }

    final key = _epoch << 40 | unwrapped;
    if (!_seen.add(key)) {
      duplicatesDropped++;
      return false;
    }
    _packets.add(
      BufferedPacket(epoch: _epoch, unwrappedSeq: unwrapped, packet: p),
    );
    _lastSeq = p.seq;
    _lastUnwrapped = unwrapped;
    _lastUptimeMs = p.uptimeMs;
    return true;
  }
}

class BufferedPacket {
  const BufferedPacket({
    required this.epoch,
    required this.unwrappedSeq,
    required this.packet,
  });
  final int epoch;
  final int unwrappedSeq;
  final BandPacket packet;
}

class SeqGap {
  const SeqGap({
    required this.epoch,
    required this.fromUnwrapped,
    required this.toUnwrapped,
  });
  final int epoch;
  final int fromUnwrapped;
  final int toUnwrapped;
  int get missing => toUnwrapped - fromUnwrapped + 1;

  @override
  String toString() =>
      'SeqGap(epoch $epoch, $fromUnwrapped..$toUnwrapped, $missing missing)';
}
