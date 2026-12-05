import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.demo});
  final DemoStore demo;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: demo, builder: (context, _) => Scaffold(
    appBar: AppBar(title: const Text('História aktivity')),
    body: demo.events.isEmpty ? const NoRecords('Žiadne udalosti.') :
      ListView(padding: const EdgeInsets.all(16), children: [
        const ScreenHeader('Posledné udalosti', 'Ukážková história úprav počas spustenia aplikácie.'),
        for (final event in demo.events) Card(child: ListTile(
          leading: const Icon(Icons.history), title: Text(event))),
      ]),
  ));
}
