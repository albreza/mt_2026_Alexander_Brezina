import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';
import 'batch_detail_screen.dart';

class ExpiryScreen extends StatelessWidget {
  const ExpiryScreen({super.key, required this.demo});
  final DemoStore demo;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: demo, builder: (context, _) {
    final items = demo.stock.where((b) => b.status != 'Vyradené').toList()
      ..sort((a, b) => a.expiry.compareTo(b.expiry));
    return Scaffold(appBar: AppBar(title: const Text('Expirácia a kvalita')),
      body: items.isEmpty ? const NoRecords('Žiadne produkty na kontrolu.') :
      ListView(padding: const EdgeInsets.all(16), children: [
        const ScreenHeader('Kontrola tovaru', 'Zoradené podľa najbližšieho dátumu.'),
        for (final b in items) Card(child: ListTile(
          title: Text(b.product),
          subtitle: Text('${b.dateType} · ${shortDate(b.expiry)}'),
          trailing: StatusPill(batchDateLabel(b), urgent: daysLeft(b.expiry) <= 3),
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BatchDetailScreen(demo: demo, batch: b))),
        )),
      ]));
  });
}
