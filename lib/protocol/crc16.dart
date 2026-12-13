import 'dart:typed_data';

/// CRC-16/CCITT-FALSE: poly 0x1021, init 0xFFFF, no reflection, no final XOR.
/// Must match the band firmware's crc16(). Check value: "123456789" -> 0x29B1.
/// Traces: REQ-PKT-02.
int crc16CcittFalse(Uint8List bytes, [int start = 0, int? end]) {
  var crc = 0xFFFF;
  final stop = end ?? bytes.length;
  for (var i = start; i < stop; i++) {
    crc ^= bytes[i] << 8;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 0x8000) != 0
          ? ((crc << 1) ^ 0x1021) & 0xFFFF
          : (crc << 1) & 0xFFFF;
    }
  }
  return crc;
}
