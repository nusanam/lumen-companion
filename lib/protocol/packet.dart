import 'dart:typed_data';

import 'crc16.dart';

/// Band -> phone packet, protocol v0.3 (docs/BAND_PROTOCOL_v0.3.md).
/// A decode never throws: bad input returns a [DecodeFailure] with a reason,
/// so one corrupt notification can't take down the stream.
const int packetLength = 20;
const int packetMagic = 0xA5;
const int packetVersion = 0x03;

enum PacketType {
  fetalHeartRate(0x01),
  fetalMovement(0x02),
  contraction(0x03);

  const PacketType(this.code);
  final int code;

  static PacketType? fromCode(int code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }
}

class PacketFlags {
  const PacketFlags(this.raw);
  final int raw;

  bool get lowSignalQuality => raw & 0x01 != 0;

  /// The FHR channel may be locked onto the mother's pulse. Clinically
  /// important: never show such a reading as the baby's heart rate. REQ-PKT-05.
  bool get maternalHeartRateSuspected => raw & 0x02 != 0;
}

sealed class Payload {
  const Payload();
}

class FetalHeartRate extends Payload {
  const FetalHeartRate({required this.bpmX4, required this.quality});
  final int bpmX4;
  final int quality;

  /// Null when the band has no FHR lock (bpm_x4 == 0).
  double? get bpm => bpmX4 == 0 ? null : bpmX4 / 4.0;
}

class FetalMovement extends Payload {
  const FetalMovement({required this.count, required this.maxIntensity});
  final int count;
  final int maxIntensity;
}

class Contraction extends Payload {
  const Contraction({required this.tocoX10});
  final int tocoX10;
  double get toco => tocoX10 / 10.0;
}

class BandPacket {
  const BandPacket({
    required this.type,
    required this.flags,
    required this.seq,
    required this.uptimeMs,
    required this.payload,
    required this.raw,
  });

  final PacketType type;
  final PacketFlags flags;
  final int seq;
  final int uptimeMs;
  final Payload payload;
  final Uint8List raw;
}

enum DecodeError {
  wrongLength,
  badMagic,
  unsupportedVersion,
  unknownType,
  crcMismatch,
}

sealed class DecodeResult {
  const DecodeResult();
}

class DecodeSuccess extends DecodeResult {
  const DecodeSuccess(this.packet);
  final BandPacket packet;
}

class DecodeFailure extends DecodeResult {
  const DecodeFailure(this.error, this.raw);
  final DecodeError error;
  final Uint8List raw;
}

/// OPEN QUESTION Q-1 (SPEC.md): the protocol doc says multi-byte fields are
/// little-endian, but every CRC in the bench capture is stored big-endian.
/// We follow the bench capture until firmware confirms.
const Endian crcByteOrder = Endian.big;

DecodeResult decodePacket(Uint8List bytes) {
  if (bytes.length != packetLength) {
    return DecodeFailure(DecodeError.wrongLength, bytes);
  }
  final data = ByteData.sublistView(bytes);
  if (data.getUint8(0) != packetMagic) {
    return DecodeFailure(DecodeError.badMagic, bytes);
  }
  if (data.getUint8(1) != packetVersion) {
    return DecodeFailure(DecodeError.unsupportedVersion, bytes);
  }
  final expectedCrc = crc16CcittFalse(bytes, 0, 18);
  if (data.getUint16(18, crcByteOrder) != expectedCrc) {
    return DecodeFailure(DecodeError.crcMismatch, bytes);
  }
  final type = PacketType.fromCode(data.getUint8(2));
  if (type == null) return DecodeFailure(DecodeError.unknownType, bytes);

  final Payload payload = switch (type) {
    PacketType.fetalHeartRate => FetalHeartRate(
      bpmX4: data.getUint16(10, Endian.little),
      quality: data.getUint8(12),
    ),
    PacketType.fetalMovement => FetalMovement(
      count: data.getUint8(10),
      maxIntensity: data.getUint8(11),
    ),
    PacketType.contraction => Contraction(
      tocoX10: data.getUint16(10, Endian.little),
    ),
  };

  return DecodeSuccess(
    BandPacket(
      type: type,
      flags: PacketFlags(data.getUint8(3)),
      seq: data.getUint16(4, Endian.little),
      uptimeMs: data.getUint32(6, Endian.little),
      payload: payload,
      raw: Uint8List.fromList(bytes),
    ),
  );
}

/// Encoder, used by the band simulator and tests. Mirrors the firmware.
Uint8List encodePacket({
  required PacketType type,
  required int seq,
  required int uptimeMs,
  required Uint8List payload8,
  int flags = 0,
}) {
  assert(payload8.length == 8);
  final bytes = Uint8List(packetLength);
  final data = ByteData.sublistView(bytes);
  data
    ..setUint8(0, packetMagic)
    ..setUint8(1, packetVersion)
    ..setUint8(2, type.code)
    ..setUint8(3, flags)
    ..setUint16(4, seq & 0xFFFF, Endian.little)
    ..setUint32(6, uptimeMs & 0xFFFFFFFF, Endian.little);
  bytes.setRange(10, 18, payload8);
  data.setUint16(18, crc16CcittFalse(bytes, 0, 18), crcByteOrder);
  return bytes;
}
