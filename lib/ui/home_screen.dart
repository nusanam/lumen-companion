import 'package:flutter/material.dart';

import '../session/session_controller.dart';
import '../transport/band_simulator.dart';
import '../transport/ble_band_transport.dart';
import '../transport/band_transport.dart';
import '../transport/simulated_band_transport.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _useSimulator = true;
  late SessionController _controller = _build();

  SessionController _build() => SessionController(
    _useSimulator
        ? SimulatedBandTransport(
            faults: const SimFaults(
              duplicateRate: 0.05,
              dropRate: 0.02,
              corruptRate: 0.02,
            ),
          )
        : BleBandTransport(
            serviceUuid:
                '00000000-0000-0000-0000-000000000000', // TODO GATT sheet
            dataCharUuid: '00000000-0000-0000-0000-000000000001',
          ),
  );

  void _switchSource(bool sim) {
    _controller.dispose();
    setState(() {
      _useSimulator = sim;
      _controller = _build();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lumen companion (demo)')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          final connected = c.link == LinkState.connected;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                title: const Text('Use band simulator'),
                subtitle: Text(c.transport.label),
                value: _useSimulator,
                onChanged: connected ? null : _switchSource,
              ),
              FilledButton(
                key: const Key('connect'),
                onPressed: connected
                    ? c.transport.disconnect
                    : c.transport.connect,
                child: Text(connected ? 'Disconnect' : 'Connect'),
              ),
              const SizedBox(height: 16),
              _Tile('Baby heart rate', c.fhrDisplay, key: const Key('fhr')),
              _Tile('Movements this session', '${c.movementCount}'),
              _Tile(
                'Uterine activity',
                c.lastContraction?.toco.toStringAsFixed(1) ?? '--',
              ),
              const Divider(),
              Text(
                'Data integrity',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              _Tile('Packets stored', '${c.buffer.packets.length}'),
              _Tile('Duplicates dropped', '${c.buffer.duplicatesDropped}'),
              _Tile('Corrupt packets rejected', '${c.totalDecodeFailures}'),
              _Tile(
                'Gaps (missing packets)',
                '${c.buffer.gaps.fold(0, (a, g) => a + g.missing)}',
              ),
              const SizedBox(height: 24),
              const Text(
                'Demo only. Not a medical device. Not for clinical use.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) =>
      ListTile(dense: true, title: Text(label), trailing: Text(value));
}
