import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_companion/main.dart';

void main() {
  testWidgets('REQ-UI-01 app streams from the simulator after Connect', (
    tester,
  ) async {
    await tester.pumpWidget(const LumenApp());
    expect(find.text('--'), findsWidgets);
    await tester.tap(find.byKey(const Key('connect')));
    await tester.pump(const Duration(seconds: 3));
    final fhr = tester.widget<ListTile>(
      find.descendant(
        of: find.byKey(const Key('fhr')),
        matching: find.byType(ListTile),
      ),
    );
    expect((fhr.trailing! as Text).data, isNot('--'));
    await tester.tap(
      find.byKey(const Key('connect')),
    ); // disconnect, stop timer
    await tester.pump();
  });
}
