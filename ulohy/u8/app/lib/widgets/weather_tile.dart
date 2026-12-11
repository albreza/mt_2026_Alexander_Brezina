import 'package:flutter/material.dart';
import '../models/city.dart';
import '../models/weather.dart';
import '../utils/weather_helpers.dart';

// Opakovane použiteľný widget jednej položky v zozname miest. Dostáva údaje aj obslužné funkcie zvonka.
class WeatherTile extends StatelessWidget {
  const WeatherTile({super.key, required this.city, required this.data,
    required this.error, required this.index, required this.editing,
    required this.onTap, required this.onDelete, this.fahrenheit = false});
  final City city;
  final CachedWeather? data;
  final String? error;
  final int index;
  final bool editing, fahrenheit;
  final VoidCallback onTap, onDelete;

  @override
  Widget build(BuildContext context) {
    // Údaje nemusia byť načítané; widget zobrazuje stav podľa dostupnosti predpovede a chyby.
    final w = data?.weather;
    final colors = Theme.of(context).colorScheme;
    return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      clipBehavior: Clip.antiAlias, child: InkWell(onTap: onTap, child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14), child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(
          color: colors.primaryContainer, borderRadius: BorderRadius.circular(14)),
          child: Icon(weatherIcon(w?.code, isDay: w?.isDay ?? true), color: colors.onPrimaryContainer, size: 29)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(city.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          Text(w == null ? (error == null ? 'Čaká na údaje' : 'Bez údajov') : description(w.code),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          if (w != null) Text('Vietor ${metric(w.wind, 'km/h')} • ${stamp(data!.fetchedAt)}',
            style: Theme.of(context).textTheme.bodySmall, maxLines: 2),
          if (error != null) Text(w == null ? error! : 'Posledné známe údaje',
            style: TextStyle(color: colors.error, fontSize: 11)),
        ])),
        const SizedBox(width: 5),
        Text(temperature(w?.temperature, fahrenheit: fahrenheit),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        // Alternatívny spôsob odstránenia mesta cez ponuku.
        PopupMenuButton<String>(tooltip: 'Možnosti mesta', enabled: !editing,
          onSelected: (_) => onDelete(), itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Odstrániť'))]),
        // Podržanie úchytu umožní presun položky v zozname.
        ReorderableDelayedDragStartListener(index: index, enabled: !editing,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
            child: Icon(Icons.drag_handle, color: colors.onSurfaceVariant))),
      ]))),
    );
  }
}
