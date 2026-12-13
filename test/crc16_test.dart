import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_companion/protocol/crc16.dart';

void main() {
  test('REQ-PKT-02 CRC-16/CCITT-FALSE matches the standard check value', () {
    expect(
      crc16CcittFalse(Uint8List.fromList(ascii.encode('123456789'))),
      0x29B1,
    );
  });
}
