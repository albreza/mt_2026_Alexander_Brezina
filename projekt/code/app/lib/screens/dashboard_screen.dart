import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';
import 'expiry_screen.dart';
import 'batch_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.demo, required this.goTab});
  final DemoStore demo;
  final ValueChanged<int> goTab;

  @override
  Widget build(BuildContext context) {
    final active = demo.stock.where((b) => b.status != 'Vyradené').toList();
    final openTasks = demo.work.where((t) => !t.done).length;
    final urgent = demo.urgent;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const InfoBanner(), const SizedBox(height: 16),
      const ScreenHeader('Prehľad predajne', 'Stav zásob a pracovných úloh na jednom mieste.'),
      Row(children: [
        Expanded(child: _Metric('Skladové dávky', '${active.length}', Icons.inventory_2_outlined)),
        const SizedBox(width: 8),
        Expanded(child: _Metric('Na kontrolu', '${urgent.length}', Icons.warning_amber_outlined)),
      ]),
      const SizedBox(height: 8),
      _Metric('Otvorené úlohy', '$openTasks', Icons.task_alt_outlined),
      const SizedBox(height: 20),
      Text('Rýchle akcie', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ActionChip(avatar: const Icon(Icons.inventory_2_outlined, size: 18), label: const Text('Otvoriť zásoby'), onPressed: () => goTab(1)),
        ActionChip(avatar: const Icon(Icons.task_alt_outlined, size: 18), label: const Text('Pracovné úlohy'), onPressed: () => goTab(2)),
        ActionChip(avatar: const Icon(Icons.grid_view_outlined, size: 18), label: const Text('Rozloženie'), onPressed: () => goTab(3)),
        ActionChip(avatar: const Icon(Icons.event_available_outlined, size: 18), label: const Text('Kontrola expirácie'),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ExpiryScreen(demo: demo)))),
      ]),
      const SizedBox(height: 20),
      Row(children: [Expanded(child: Text('Potraviny na kontrolu', style: Theme.of(context).textTheme.titleLarge)),
        TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ExpiryScreen(demo: demo))),
          child: const Text('Zobraziť všetko'))]),
      if (urgent.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Momentálne nič nevyžaduje kontrolu.')),
      for (final batch in urgent.take(4)) Card(child: ListTile(
        leading: const Icon(Icons.warning_amber),
        title: Text(batch.product), subtitle: Text('${batch.zone} · ${batch.lot}'),
        trailing: StatusPill(batchDateLabel(batch), urgent: true),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BatchDetailScreen(demo: demo, batch: batch))),
      )),
    ]);
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.title, this.value, this.icon);
  final String title, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
    Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: Theme.of(context).textTheme.headlineSmall),
      Text(title, style: Theme.of(context).textTheme.bodySmall),
    ])),
  ])));
}
