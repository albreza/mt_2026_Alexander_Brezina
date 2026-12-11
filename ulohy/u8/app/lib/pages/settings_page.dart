import 'package:flutter/material.dart';
import '../models/settings.dart';

// Obrazovka nastavení. Pracuje s lokálnou kópiou, aby zrušenie nezmenilo pôvodné hodnoty.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.initial, required this.requestAlertPermission});
  final Settings initial;
  final Future<bool> Function() requestAlertPermission;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late Settings _value;
  bool _askingPermission = false;
  @override
  // Pracovnú kópiu inicializujeme z aktuálnych nastavení.
  void initState() { super.initState(); _value = widget.initial; }

  // Oprávnenie žiadame výhradne pri zapínaní výstrah. Zamietnutie ponechá prepínač vypnutý.
  Future<void> _toggleAlerts(bool enabled) async {
    if (!enabled) {
      setState(() => _value = _value.copyWith(alerts: false));
      return;
    }
    setState(() => _askingPermission = true);
    var allowed = false;
    try {
      allowed = await widget.requestAlertPermission();
    } catch (_) {
      // Chyba natívneho dialógu sa správa rovnako ako zamietnutie.
    }
    if (!mounted) return;
    setState(() {
      _askingPermission = false;
      _value = _value.copyWith(alerts: allowed);
    });
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Notifikácie nie sú povolené. Skontroluj nastavenia aplikácie v systéme.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Nastavenia')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Text('JEDNOTKY A VZHĽAD', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      Card(child: Column(children: [
        SwitchListTile(secondary: const Icon(Icons.thermostat), title: const Text('Fahrenheit (°F)'),
          subtitle: Text(_value.fahrenheit ? 'Zobrazujem °F' : 'Zobrazujem °C'),
          value: _value.fahrenheit, onChanged: (v) => setState(() => _value = _value.copyWith(fahrenheit: v))),
        const Divider(height: 1),
        SwitchListTile(secondary: const Icon(Icons.dark_mode_outlined), title: const Text('Tmavý režim'),
          value: _value.dark, onChanged: (v) => setState(() => _value = _value.copyWith(dark: v))),
      ])),
      const SizedBox(height: 24),
      Text('UPOZORNENIA', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      Card(child: SwitchListTile(
        secondary: const Icon(Icons.notifications_outlined),
        title: const Text('Upozornenia na počasie'),
        subtitle: const Text('Mráz alebo dážď zajtra v mojich mestách, najviac raz za deň.'),
        value: _value.alerts,
        onChanged: _askingPermission ? null : _toggleAlerts,
      )),
      const SizedBox(height: 24),
      Text('POHYB ZARIADENIA', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      Card(child: SwitchListTile(
        secondary: const Icon(Icons.vibration),
        title: const Text('Obnovenie zatrasením'),
        subtitle: const Text('Na hlavnej obrazovke zatras zariadením.'),
        value: _value.shakeRefresh,
        onChanged: (v) => setState(() => _value = _value.copyWith(shakeRefresh: v)),
      )),
      const SizedBox(height: 24),
      Text('AKTUALIZÁCIA', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Automatická obnova', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8), const Text('Interval sa používa počas behu aplikácie.'),
        const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [
          for (final interval in Settings.intervals) ChoiceChip(
            label: Text(switch (interval) {0 => 'Vypnutá', 30 => '30 s', 60 => '1 min', _ => '5 min'}),
            selected: _value.refreshEvery == interval,
            onSelected: (_) => setState(() => _value = _value.copyWith(refreshEvery: interval))),
        ]),
      ]))),
      const SizedBox(height: 24),
      // Potvrdenie vráti upravené nastavenia hlavnej obrazovke; samotný zápis vykoná controller.
      FilledButton.icon(onPressed: _askingPermission ? null : () => Navigator.pop(context, _value), icon: const Icon(Icons.save_outlined), label: const Text('Uložiť nastavenia')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Zrušiť')),
    ])));
}
