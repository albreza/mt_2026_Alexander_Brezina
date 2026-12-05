import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';

class LayoutsScreen extends StatelessWidget {
  const LayoutsScreen({super.key, required this.demo});
  final DemoStore demo;

  Future<void> addLayout(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    String enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nový pôdorys'),
        content: Form(
          key: formKey,
          child: TextFormField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Názov plánu'),
            validator: (value) {
              final name = (value ?? '').trim();
              return name.length < 3 ? 'Zadaj aspoň 3 znaky.' : null;
            },
            onSaved: (value) => enteredName = (value ?? '').trim(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              formKey.currentState!.save();
              Navigator.of(dialogContext).pop(enteredName);
            },
            child: const Text('Pridať'),
          ),
        ],
      ),
    );
    if (!context.mounted || name == null) return;
    demo.addLayout(name);
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const ScreenHeader('Rozloženie predajne', 'Prehľad dostupných pôdorysov a ich sekcií.'),
    if (demo.plans.isEmpty) const Padding(padding: EdgeInsets.all(24),
      child: Text('Zatiaľ nie sú vytvorené žiadne plány.')),
    for (final plan in demo.plans) Card(child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.map_outlined)),
      title: Text(plan.title),
      subtitle: Text('${plan.zones.length} sekcií'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => LayoutDetailScreen(layout: plan))),
    )),
    const SizedBox(height: 12),
    if (demo.manager) OutlinedButton.icon(onPressed: () => addLayout(context),
      icon: const Icon(Icons.add), label: const Text('Pridať nový plán')),
  ]);
}

class LayoutDetailScreen extends StatelessWidget {
  const LayoutDetailScreen({super.key, required this.layout});
  final StoreLayout layout;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(layout.title)),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const InfoBanner(), const SizedBox(height: 16),
      const ScreenHeader('Plán sekcií', 'Jednoduchý orientačný pôdorys predajne.'),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, childAspectRatio: 1.5, crossAxisSpacing: 10, mainAxisSpacing: 10),
        itemCount: layout.zones.length,
        itemBuilder: (context, index) => Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: Center(child: Padding(padding: const EdgeInsets.all(10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.grid_view, size: 25), const SizedBox(height: 6),
              Text(layout.zones[index], textAlign: TextAlign.center),
            ])),
          ),
        ),
      ),
      const SizedBox(height: 14),
      const Text('V ďalšej etape sa pridá presúvanie a ukladanie pozícií regálov cez Firestore.'),
    ]),
  );
}
