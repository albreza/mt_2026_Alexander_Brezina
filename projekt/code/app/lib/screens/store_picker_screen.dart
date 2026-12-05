import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../widgets/common.dart';
import 'store_shell_screen.dart';

class StorePickerScreen extends StatefulWidget {
  const StorePickerScreen({super.key, required this.demo});
  final DemoStore demo;
  @override
  State<StorePickerScreen> createState() => _StorePickerScreenState();
}

class _StorePickerScreenState extends State<StorePickerScreen> {
  Future<void> createStore() async {
    // TextFormField si spravuje svoj controller sam. Vyhneme sa tak jeho
    // predcasnemu dispose() pocas animacie zatvarania dialogu.
    String enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nová ukážková predajňa'),
        content: TextFormField(
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Názov predajne'),
          onChanged: (value) => enteredName = value,
          onFieldSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(enteredName.trim()),
            child: const Text('Pridať'),
          ),
        ],
      ),
    );
    if (!mounted || name == null) return;
    if (name.length < 3) {
      showDemoSnack(context, 'Zadaj aspoň 3 znaky.');
      return;
    }
    widget.demo.createStore(name);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.demo, builder: (context, _) => Scaffold(
    appBar: AppBar(title: const Text('FullShelves')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const InfoBanner(), const SizedBox(height: 22),
      const ScreenHeader('Moje predajne', 'Vyber predajňu na otvorenie pracovného prehľadu.'),
      for (final store in widget.demo.stores) Card(child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(child: const Icon(Icons.storefront_outlined)),
        title: Text(store.name), subtitle: Text(store.address),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          widget.demo.selectStore(store.id);
          Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StoreShellScreen(demo: widget.demo)));
        },
      )),
      const SizedBox(height: 14),
      OutlinedButton.icon(onPressed: createStore, icon: const Icon(Icons.add_business),
        label: const Text('Pridať ukážkovú predajňu')),
      const SizedBox(height: 20),
      const Text('Funkčná navigácia na kontrolu 8. 12. Firebase účty a synchronizácia sa doplnia v ďalšej etape.'),
    ]),
  ));
}
