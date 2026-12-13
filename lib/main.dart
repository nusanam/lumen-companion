import 'package:flutter/material.dart';

import 'ui/home_screen.dart';

void main() => runApp(const LumenApp());

class LumenApp extends StatelessWidget {
  const LumenApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Lumen companion',
    theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    home: const HomeScreen(),
  );
}
