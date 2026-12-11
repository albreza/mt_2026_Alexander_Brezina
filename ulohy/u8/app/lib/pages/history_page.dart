import 'package:flutter/material.dart';
import '../models/city.dart';
import '../models/temperature_sample.dart';
import '../repositories/temperature_history.dart';
import '../utils/weather_helpers.dart';
import '../widgets/temperature_chart.dart';

// Obrazovka lokálnej histórie: číta záznamy vybraného mesta bez potreby internetu.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.city, required this.history, required this.fahrenheit});
  final City city;
  final TemperatureHistory history;
  final bool fahrenheit;
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  // Uchováva Future načítania, aby sa databáza nedotazovala pri každom prekreslení.
  late Future<List<TemperatureSample>> _future;
  @override
  void initState() { super.initState(); _future = widget.history.load(widget.city.id!); }
  // Vytvorí novú požiadavku na načítanie histórie a aktualizuje FutureBuilder.
  Future<void> _reload() async {
    final future = widget.history.load(widget.city.id!);
    setState(() => _future = future);
    try { await future; } catch (_) { /* Chybu zobrazí FutureBuilder. */ }
  }
  // Pred vymazaním záznamov si vyžiada potvrdenie; po úspechu znovu načíta históriu.
  Future<void> _clear() async {
    final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Vymazať históriu?'), content: const Text('Odstránia sa lokálne záznamy teplôt tohto mesta. Samotné mesto a cache zostanú.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Zrušiť')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Vymazať'))]));
    if (confirm != true || !mounted) return;
    try {
      await widget.history.clear(widget.city.id!);
      if (mounted) await _reload();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Históriu sa nepodarilo vymazať.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('História • ${widget.city.name}'),
    actions: [IconButton(tooltip: 'Vymazať históriu', onPressed: _clear, icon: const Icon(Icons.delete_outline))]),
    // FutureBuilder rozlišuje čakanie, chybu a úspešné načítanie záznamov.
    body: SafeArea(child: FutureBuilder<List<TemperatureSample>>(future: _future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Históriu sa nepodarilo načítať.'), TextButton(onPressed: _reload, child: const Text('Skúsiť znova'))]));
      final samples = snapshot.data ?? [];
      return RefreshIndicator(onRefresh: _reload, child: ListView(physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16), children: [
          Text('Lokálne záznamy teploty', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8), const Text('Pri každom úspešnom stiahnutí uložíme aktuálnu teplotu z modelu Open-Meteo. Najviac 200 záznamov na mesto. História funguje aj bez internetu.'),
          const SizedBox(height: 16),
          if (samples.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(24), child: Text('Zatiaľ nemáš záznamy. Vráť sa na detail a obnov počasie.')))
          else ...[
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${samples.length} záznamov', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8), TemperatureChart(samples: samples, fahrenheit: widget.fahrenheit),
            ]))),
            const SizedBox(height: 16), Text('Najnovšie záznamy', style: Theme.of(context).textTheme.titleLarge),
            // Pod grafom vypíše najnovšie záznamy ako prvé.
            for (final sample in samples.reversed) ListTile(dense: true, leading: const Icon(Icons.thermostat),
              title: Text('${stamp(sample.fetchedAt)}:${two(sample.fetchedAt.second)}'),
              trailing: Text(temperature(sample.celsius, fahrenheit: widget.fahrenheit), style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ]));
    })));
}
