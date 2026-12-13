import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_companion/protocol/packet.dart';
import 'package:lumen_companion/session/session_buffer.dart';
import 'package:lumen_companion/transport/band_simulator.dart';

void main() {
  test(
    'REQ-SIM-01 a clean simulated session decodes with no gaps or duplicates',
    () {
      final buf = SessionBuffer();
      for (final n in BandSimulator(seed: 1, startSeq: 65500).run(120)) {
        buf.add((decodePacket(n) as DecodeSuccess).packet);
      }
      expect(buf.gaps, isEmpty);
      expect(buf.duplicatesDropped, 0);
      expect(buf.packets.length, greaterThan(150)); // FHR + toco + movement
    },
  );

  test('REQ-SIM-02 injected faults are caught by decoder and buffer', () {
    final sim = BandSimulator(
      seed: 7,
      faults: const SimFaults(
        dropRate: 0.05,
        corruptRate: 0.05,
        duplicateRate: 0.05,
      ),
    );
    final buf = SessionBuffer();
    var corrupt = 0;
    for (final n in sim.run(600)) {
      switch (decodePacket(n)) {
        case DecodeSuccess(:final packet):
          buf.add(packet);
        case DecodeFailure():
          corrupt++;
      }
    }
    expect(corrupt, greaterThan(0));
    expect(buf.duplicatesDropped, greaterThan(0));
    expect(buf.gaps, isNotEmpty);
    final seqs = buf.packets.map((p) => p.unwrappedSeq).toList();
    expect(seqs.toSet().length, seqs.length, reason: 'no stored duplicates');
  });

  test('REQ-SES-04 a band reboot starts a new epoch instead of a fake gap', () {
    final buf = SessionBuffer();
    for (final n in BandSimulator(
      seed: 3,
      faults: const SimFaults(rebootAtTick: 30),
    ).run(60)) {
      buf.add((decodePacket(n) as DecodeSuccess).packet);
    }
    expect(buf.epoch, 1);
    expect(buf.gaps, isEmpty);
    expect(buf.duplicatesDropped, 0);
  });

  test(
    'REQ-PKT-05 maternal-HR episode is flagged on every FHR packet in it',
    () {
      final sim = BandSimulator(
        faults: const SimFaults(maternalHrFrom: 10, maternalHrTo: 19),
      );
      final fhr = sim
          .run(30)
          .map((n) => (decodePacket(n) as DecodeSuccess).packet)
          .where((p) => p.type == PacketType.fetalHeartRate)
          .toList();
      expect(fhr.where((p) => p.flags.maternalHeartRateSuspected).length, 10);
    },
  );
}
