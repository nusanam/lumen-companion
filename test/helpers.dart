import 'dart:io';
import 'dart:typed_data';

Uint8List hex(String s) {
  final out = Uint8List(s.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(s.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

List<Uint8List> benchCapture() => File('test/fixtures/bench-capture.hex')
    .readAsLinesSync()
    .where((l) => l.trim().isNotEmpty)
    .map((l) => hex(l.trim()))
    .toList();
