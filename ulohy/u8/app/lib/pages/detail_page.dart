import 'package:flutter/material.dart';
import '../models/city.dart';
import '../utils/weather_helpers.dart';
import '../weather_controller.dart';
import 'history_page.dart';
import '../services/weather_share_service.dart';
import '../widgets/share_weather_sheet.dart';
import '../widgets/wind_compass_card.dart';

// Prezentačná vrstva: detail aktuálneho počasia a predpovedí pre vybrané mesto.
class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.city, required this.controller});
  final City city;
  final WeatherController controller;

  @override
  // Pri zmene stavu controllera sa obnovia aj údaje na detaile mesta.
  Widget build(BuildContext context) => ListenableBuilder(listenable: controller,
    builder: (context, _) {
      // Predpoveď vyhľadáme podľa ID mesta, nie podľa jeho pozície v zozname.
      final data = controller.weather[city.id];
      final w = data?.weather;
      final error = controller.errors[city.id] ?? (controller.noNetwork ? 'Offline – bez pripojenia' : null);
      final f = controller.settings.fahrenheit;
      return Scaffold(appBar: AppBar(title: Text(city.name), actions: [
        // Zdieľať možno aj uloženú cache. Ak údaje chýbajú, tlačidlo je vypnuté.
        IconButton(tooltip: 'Zdieľať počasie', icon: const Icon(Icons.share_outlined),
          onPressed: data == null ? null : () {
            final text = weatherShareText(city, data, fahrenheit: f, offline: error != null);
            showModalBottomSheet<void>(context: context, isScrollControlled: true,
              showDragHandle: true, builder: (_) => ShareWeatherSheet(text: text, cityName: city.name));
          }),
        IconButton(tooltip: 'Obnoviť', onPressed: controller.refreshing ? null : controller.refresh, icon: const Icon(Icons.refresh)),
      ]), body: SafeArea(child: RefreshIndicator(onRefresh: controller.refresh,
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(16), children: [
          if (controller.refreshing) const LinearProgressIndicator(),
          Padding(padding: const EdgeInsets.only(bottom: 12), child: OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
              HistoryPage(city: city, history: controller.history, fahrenheit: f))),
            icon: const Icon(Icons.show_chart), label: const Text('História teplôt'))),
          if (error != null) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(
            w == null ? error : 'Posledné známe údaje: ${stamp(data!.fetchedAt)} • $error'))),
          // Bez dostupných údajov zobrazíme chybový stav s možnosťou opakovať obnovu.
          if (w == null) Padding(padding: const EdgeInsets.all(24), child: Column(children: [
            const Icon(Icons.cloud_off_outlined, size: 48), const SizedBox(height: 12),
            const Text('Počasie zatiaľ nie je dostupné.'),
            TextButton(onPressed: controller.refreshing ? null : controller.refresh, child: const Text('Skúsiť znova')),
          ])) else ...[
            Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF12385C), Color(0xFF087F8C)],
                begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(28)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(city.region, style: const TextStyle(color: Colors.white70)),
                Row(children: [Expanded(child: Text(temperature(w.temperature, fahrenheit: f),
                  style: const TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w700))),
                  Icon(weatherIcon(w.code, isDay: w.isDay), size: 76, color: Colors.white)]),
                Text(description(w.code), style: const TextStyle(color: Colors.white, fontSize: 22)),
                const SizedBox(height: 8), Text('Pocitovo ${temperature(w.feelsLike, fahrenheit: f)}', style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 12), Text('Aktualizované ${stamp(data!.fetchedAt)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
            const SizedBox(height: 16),
            Row(children: [Expanded(child: _MetricCard(Icons.air, 'Vietor', metric(w.wind, 'km/h'))),
              Expanded(child: _MetricCard(Icons.water_drop_outlined, 'Vlhkosť', metric(w.humidity, '%')))]),
            WindCompassCard(windDirection: w.windDirection, windSpeed: w.wind),
            if (w.daily.isNotEmpty) Row(children: [
              Expanded(child: _MetricCard(Icons.wb_twilight, 'Východ slnka', apiClock(w.daily.first.sunrise))),
              Expanded(child: _MetricCard(Icons.nights_stay_outlined, 'Západ slnka', apiClock(w.daily.first.sunset)))]),
            const SizedBox(height: 16),
            // Hodinová predpoveď je vodorovný zoznam kariet.
            Text('Nasledujúcich 24 hodín', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (w.hourly.isEmpty) const Text('Hodinová predpoveď nie je dostupná.'),
            SizedBox(height: 146, child: ListView.separated(scrollDirection: Axis.horizontal,
              itemCount: w.hourly.length, separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final h = w.hourly[i];
                return Card(child: SizedBox(width: 83, child: Padding(padding: const EdgeInsets.all(8),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    Text(apiClock(h.time)), Icon(weatherIcon(h.code)),
                    Text(temperature(h.temperature, fahrenheit: f), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(metric(h.rain, '%'), style: Theme.of(context).textTheme.bodySmall),
                  ]))));
              })),
            const SizedBox(height: 16), Text('Predpoveď na 7 dní', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            // Denná predpoveď zobrazí minimum, maximum, typ počasia a pravdepodobnosť zrážok.
            if (w.daily.isEmpty) const Text('Denná predpoveď nie je dostupná.'),
            for (final d in w.daily) Card(child: ListTile(leading: Icon(weatherIcon(d.code)),
              title: Text(dayLabel(d.date)), subtitle: Text('${description(d.code)} • ${metric(d.rain, '%')}'),
              trailing: Text('${temperature(d.low, fahrenheit: f)} / ${temperature(d.high, fahrenheit: f)}'))),
            const SizedBox(height: 16),
            Text('Časy predpovede sú miestne pre mesto (${w.timezone}). Zdroj: Open-Meteo.',
              style: Theme.of(context).textTheme.bodySmall),
          ],
        ]))));
    });
}

// Opakovane použiteľná karta pre jednotlivé meteorologické údaje.
class _MetricCard extends StatelessWidget {
  const _MetricCard(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary), const SizedBox(height: 8),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
    ])));
}
