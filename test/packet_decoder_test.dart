import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_companion/protocol/packet.dart';

import 'helpers.dart';

void main() {
  final capture = benchCapture();

  test('REQ-PKT-01 decodes a v0.3 FHR packet from the bench capture', () {
    final r = decodePacket(capture[0]) as DecodeSuccess;
    expect(r.packet.type, PacketType.fetalHeartRate);
    expect(r.packet.seq, 65528);
    expect((r.packet.payload as FetalHeartRate).bpm, closeTo(142, 0.01));
  });

  test('REQ-PKT-01 decodes movement and contraction payloads', () {
    final mov = (decodePacket(capture[5]) as DecodeSuccess).packet.payload;
    expect(mov, isA<FetalMovement>());
    final toco =
        (decodePacket(capture[4]) as DecodeSuccess).packet.payload
            as Contraction;
    expect(toco.toco, closeTo(21.0, 0.01));
  });

  test('REQ-PKT-02 rejects a packet whose CRC does not match', () {
    final r = decodePacket(capture[11]);
    expect(r, isA<DecodeFailure>());
    expect((r as DecodeFailure).error, DecodeError.crcMismatch);
  });

  test('REQ-PKT-03 rejects a short packet without throwing', () {
    final r = decodePacket(capture[12]) as DecodeFailure;
    expect(r.error, DecodeError.wrongLength);
  });

  test('REQ-PKT-03 rejects bad magic and unknown version', () {
    final bad = Uint8List.fromList(capture[0])..[0] = 0x00;
    expect((decodePacket(bad) as DecodeFailure).error, DecodeError.badMagic);
    final v4 = Uint8List.fromList(capture[0])..[1] = 0x04;
    expect(
      (decodePacket(v4) as DecodeFailure).error,
      DecodeError.unsupportedVersion,
    );
  });

  test('REQ-PKT-04 bpm_x4 of 0 means no FHR lock, not 0 bpm', () {
    final r = decodePacket(capture[9]) as DecodeSuccess;
    expect((r.packet.payload as FetalHeartRate).bpm, isNull);
    expect(r.packet.flags.lowSignalQuality, isTrue);
  });

  test('REQ-PKT-05 surfaces the maternal-heart-rate-suspected flag', () {
    final r = decodePacket(capture[10]) as DecodeSuccess;
    expect(r.packet.flags.maternalHeartRateSuspected, isTrue);
  });

  test('REQ-PKT-06 encode then decode round-trips', () {
    final bytes = encodePacket(
      type: PacketType.contraction,
      seq: 0xFFFF,
      uptimeMs: 123456,
      payload8: Uint8List.fromList([0xE8, 0x03, 0, 0, 0, 0, 0, 0]),
    );
    final p = (decodePacket(bytes) as DecodeSuccess).packet;
    expect(p.seq, 0xFFFF);
    expect(p.uptimeMs, 123456);
    expect((p.payload as Contraction).toco, 100.0);
  });
}
