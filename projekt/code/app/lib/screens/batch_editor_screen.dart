import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';

class BatchEditorScreen extends StatefulWidget {
  const BatchEditorScreen({super.key, required this.demo, this.batch});
  final DemoStore demo;
  final StockBatch? batch;
  @override
  State<BatchEditorScreen> createState() => _BatchEditorScreenState();
}

class _BatchEditorScreenState extends State<BatchEditorScreen> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController product;
  late final TextEditingController lot;
  late final TextEditingController zone;
  late final TextEditingController count;
  late DateTime expiry;
  late String type;

  @override
  void initState() {
    super.initState();
    final b = widget.batch;
    product = TextEditingController(text: b?.product ?? '');
    lot = TextEditingController(text: b?.lot ?? '');
    zone = TextEditingController(text: b?.zone ?? 'Chladené');
    count = TextEditingController(text: b == null ? '1' : '${b.count}');
    expiry = b?.expiry ?? DateTime.now().add(const Duration(days: 7));
    type = b?.dateType ?? 'Spotrebujte do';
  }

  @override
  void dispose() { product.dispose(); lot.dispose(); zone.dispose(); count.dispose(); super.dispose(); }

  Future<void> pickDate() async {
    final date = await showDatePicker(context: context, initialDate: expiry,
      firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (date != null && mounted) setState(() => expiry = date);
  }

  void submit() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    widget.demo.saveBatch(editing: widget.batch, product: product.text.trim(), lot: lot.text.trim(),
      zone: zone.text.trim(), count: int.parse(count.text), expiry: expiry, dateType: type);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.batch == null ? 'Pridať skladovú dávku' : 'Upraviť dávku')),
    body: Form(key: formKey, child: ListView(padding: const EdgeInsets.all(16), children: [
      const InfoBanner(), const SizedBox(height: 16),
      const ScreenHeader('Údaje produktu', 'Na kontrolu navigácie stačia ukážkové údaje.'),
      TextFormField(controller: product, decoration: const InputDecoration(labelText: 'Produkt'),
        validator: (value) => (value == null || value.trim().isEmpty) ? 'Zadaj názov produktu' : null),
      const SizedBox(height: 12),
      TextFormField(controller: lot, decoration: const InputDecoration(labelText: 'Číslo šarže'),
        validator: (value) => (value == null || value.trim().isEmpty) ? 'Zadaj šaržu' : null),
      const SizedBox(height: 12),
      TextFormField(controller: zone, decoration: const InputDecoration(labelText: 'Sekcia / regál'),
        validator: (value) => (value == null || value.trim().isEmpty) ? 'Zadaj umiestnenie' : null),
      const SizedBox(height: 12),
      TextFormField(controller: count, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Počet kusov'),
        validator: (value) {
          final number = int.tryParse(value ?? '');
          return number == null || number < 1 ? 'Zadaj kladný celý počet' : null;
        }),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: type,
        decoration: const InputDecoration(labelText: 'Typ dátumu'),
        items: ['Spotrebujte do', 'Min. trvanlivosť', 'Kontrola kvality']
          .map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
        onChanged: (value) { if (value != null) setState(() => type = value); }),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: pickDate, icon: const Icon(Icons.event),
        label: Text('Dátum: ${shortDate(expiry)}')),
      const SizedBox(height: 22),
      FilledButton.icon(onPressed: submit, icon: const Icon(Icons.save_outlined),
        label: const Text('Uložiť v ukážke')),
    ])),
  );
}
