import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';
import 'batch_detail_screen.dart';
import 'batch_editor_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.demo});
  final DemoStore demo;
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String query = '';
  String filter = 'Všetky';

  @override
  Widget build(BuildContext context) {
    final items = widget.demo.stock.where((b) {
      final matchesText = '${b.product} ${b.lot} ${b.zone}'.toLowerCase().contains(query.toLowerCase());
      final matchesFilter = filter == 'Všetky' || (filter == 'Na kontrolu' && daysLeft(b.expiry) <= 3) ||
        (filter == 'Aktívne' && b.status != 'Vyradené');
      return matchesText && matchesFilter;
    }).toList();
    return Stack(children: [
      ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 86), children: [
        const ScreenHeader('Skladové dávky', 'Vyhľadávanie, evidencia a kontrola zásob.'),
        TextField(decoration: const InputDecoration(labelText: 'Hľadať produkt alebo šaržu',
          prefixIcon: Icon(Icons.search)), onChanged: (value) => setState(() => query = value)),
        const SizedBox(height: 12),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final value in ['Všetky', 'Aktívne', 'Na kontrolu'])
            Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(
              label: Text(value), selected: filter == value,
              onSelected: (_) => setState(() => filter = value))),
        ])),
        const SizedBox(height: 10),
        if (items.isEmpty) const Padding(padding: EdgeInsets.all(28), child:
          Center(child: Text('Žiadne produkty pre zvolený filter.'))),
        for (final item in items) Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
          title: Text(item.product),
          subtitle: Text('${item.lot} · ${item.zone} · ${item.count} ks'),
          trailing: StatusPill(item.status == 'Vyradené' ? 'Vyradené' : batchDateLabel(item),
            urgent: item.status != 'Vyradené' && daysLeft(item.expiry) <= 3),
          onTap: () => Navigator.push(context,
            MaterialPageRoute<void>(builder: (_) => BatchDetailScreen(demo: widget.demo, batch: item))),
        )),
      ]),
      Positioned(right: 16, bottom: 14, child: FloatingActionButton.extended(
        heroTag: 'addBatch', icon: const Icon(Icons.add), label: const Text('Nová dávka'),
        onPressed: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => BatchEditorScreen(demo: widget.demo))))),
    ]);
  }
}
