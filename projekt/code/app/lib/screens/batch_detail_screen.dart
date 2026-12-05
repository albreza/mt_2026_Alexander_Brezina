import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';
import 'batch_editor_screen.dart';

class BatchDetailScreen extends StatelessWidget {
  const BatchDetailScreen({super.key, required this.demo, required this.batch});
  final DemoStore demo;
  final StockBatch batch;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: demo, builder: (context, _) => Scaffold(
    appBar: AppBar(title: const Text('Detail dávky')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const InfoBanner(), const SizedBox(height: 16),
      Text(batch.product, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Align(alignment: Alignment.centerLeft, child: StatusPill(batch.status)),
      const SizedBox(height: 16),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.qr_code), title: const Text('Šarža'), subtitle: Text(batch.lot)),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.pin_drop_outlined), title: const Text('Umiestnenie'), subtitle: Text(batch.zone)),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.inventory_outlined), title: const Text('Počet'), subtitle: Text('${batch.count} kusov')),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.event_outlined), title: Text(batch.dateType),
          subtitle: Text('${shortDate(batch.expiry)} (${batchDateLabel(batch)})')),
      ])),
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: () => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => BatchEditorScreen(demo: demo, batch: batch))),
        icon: const Icon(Icons.edit_outlined), label: const Text('Upraviť dávku')),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: () async {
        final status = await showModalBottomSheet<String>(context: context,
          builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const ListTile(title: Text('Zaznamenať kontrolu kvality')),
            for (final option in ['Na sklade', 'Skontrolované', 'Vyradené'])
              ListTile(title: Text(option), onTap: () => Navigator.pop(ctx, option)),
          ])));
        if (status != null) demo.setBatchStatus(batch, status);
      }, icon: const Icon(Icons.fact_check_outlined), label: const Text('Zmeniť stav dávky')),
      const SizedBox(height: 8),
      Text('Poznámka: zmeny v tejto ukážke neputujú do Firebase a po reštarte sa obnovia pôvodné údaje.',
        style: Theme.of(context).textTheme.bodySmall),
    ]),
  ));
}
