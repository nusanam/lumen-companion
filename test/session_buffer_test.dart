import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_companion/protocol/packet.dart';
import 'package:lumen_companion/session/session_buffer.dart';

import 'helpers.dart';

void main() {
  SessionBuffer fromCapture() {
    final buf = SessionBuffer();
    for (final bytes in benchCapture()) {
      final r = decodePacket(bytes);
      if (r is DecodeSuccess) buf.add(r.packet);
    }
    return buf;
  }

  test('REQ-SES-01 drops a notification delivered twice', () {
    expect(fromCapture().duplicatesDropped, 1);
  });

  test('REQ-SES-02 unwraps seq across 65535 -> 0', () {
    final seqs = fromCapture().packets.map((p) => p.unwrappedSeq).toList();
    expect(seqs, [
      65528,
      65529,
      65530,
      65531,
      65532,
      65533,
      65534,
      65535,
      65536,
      65538,
      65541,
      65542,
    ]);
  });

  test('REQ-SES-03 reports gaps so the phone knows what is missing', () {
    final gaps = fromCapture().gaps;
    expect(gaps.map((g) => (g.fromUnwrapped, g.toUnwrapped)).toList(), [
      (65537, 65537),
      (65539, 65540),
    ]);
  });
}
