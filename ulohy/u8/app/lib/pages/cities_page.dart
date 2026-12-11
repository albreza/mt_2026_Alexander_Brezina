import 'package:flutter/material.dart';
import '../models/city.dart';
import '../weather_controller.dart';
import '../widgets/weather_tile.dart';
import '../widgets/location_tile.dart';
import '../services/location_service.dart';
import 'detail_page.dart';
import 'search_page.dart';
import 'settings_page.dart';
import '../models/settings.dart';
import '../utils/weather_helpers.dart';

// Prezentačná vrstva: hlavná obrazovka s mestami. Logiku ukladania a obnovy deleguje na controller.
class CitiesPage extends StatelessWidget {
  const CitiesPage({super.key, required this.controller,
    required this.location});
  final WeatherController controller;
  final LocationService location;

  // Otvorí vyhľadávanie a po návrate odovzdá vybrané mesto controlleru na pridanie.
  Future<void> _search(BuildContext context) async {
    final city = await Navigator.push<City>(context, MaterialPageRoute(builder: (_) =>
      SearchPage(api: controller.api, isSaved: controller.hasCity)));
    if (city == null || !context.mounted) return;
    final error = await controller.add(city);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  // Otvorí nastavenia; ak používateľ potvrdí zmeny, controller ich uloží.
  Future<void> _settings(BuildContext context) async {
    final value = await Navigator.push<Settings>(context, MaterialPageRoute(builder: (_) => SettingsPage(initial: controller.settings,
      requestAlertPermission: controller.requestAlertPermission)));
    if (value != null && context.mounted) await controller.updateSettings(value);
  }

  @override
  // ListenableBuilder reaguje na notifyListeners() a zobrazí aktuálny stav bez ručného setState.
  Widget build(BuildContext context) => ListenableBuilder(listenable: controller,
    builder: (context, _) {
      final c = controller;
      return Scaffold(appBar: AppBar(title: const Text('Počasie'), actions: [
        IconButton(tooltip: 'Obnoviť', onPressed: c.refreshing || c.initializing ? null : c.refresh, icon: const Icon(Icons.refresh)),
        IconButton(tooltip: 'Nastavenia', onPressed: () => _settings(context), icon: const Icon(Icons.settings_outlined)),
        IconButton(tooltip: 'Vyhľadať mesto', onPressed: c.editing || c.initializing ? null : () => _search(context), icon: const Icon(Icons.search)),
      ]), floatingActionButton: FloatingActionButton.extended(onPressed: c.editing || c.initializing ? null : () => _search(context),
        icon: const Icon(Icons.add_location_alt_outlined), label: const Text('Pridať mesto')),
        // Podľa stavu zobrazíme načítavanie, chybu inicializácie alebo samotný zoznam.
        body: SafeArea(child: c.initializing ? const Center(child: CircularProgressIndicator()) :
          c.startupError != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(c.startupError!), TextButton(onPressed: c.start, child: const Text('Skúsiť znova')),
          ])) : Column(children: [
            if (c.refreshing) const LinearProgressIndicator(),
            if (!c.refreshing && c.settings.refreshEvery > 0) Padding(
              padding: const EdgeInsets.all(8), child: Text('Ďalšia obnova o ${c.secondsLeft} s', style: Theme.of(context).textTheme.bodySmall)),
            if (c.settings.refreshEvery == 0) const Padding(padding: EdgeInsets.all(8), child: Text('Automatická obnova vypnutá', style: TextStyle(fontSize: 12))),
            if (c.offline) _Notice(text: '${c.noNetwork ? 'Offline – bez pripojenia.' : 'Niektoré údaje sa nepodarilo obnoviť.'} '
              '${c.oldestCached == null ? 'Chýbajú aktuálne údaje.' : 'Uložené údaje od ${stamp(c.oldestCached!)}.'}',
              onRetry: c.refreshing ? null : c.refresh),
            if (c.storageError != null) _Notice(text: c.storageError!),
            // Potiahnutie nadol vyvolá obnovu. ReorderableListView umožňuje meniť poradie položiek.
            Expanded(child: RefreshIndicator(onRefresh: c.refresh,
              child: ReorderableListView.builder(
                physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 100),
                header: Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  LocationTile(location: location, api: c.api,
                    fahrenheit: c.settings.fahrenheit, refreshToken: c.locationRefreshToken),
                  Text('MOJE MESTÁ', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.8,
                    color: Theme.of(context).colorScheme.primary, fontSize: 12)),
                  const SizedBox(height: 6), Text('Počasie na jednom mieste', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8), Text(c.cities.isEmpty ? 'Pridaj svoje prvé mesto.' :
                    '${c.cities.length} miest • Potiahni doľava na odstránenie, podrž úchyt na presun.',
                    style: Theme.of(context).textTheme.bodySmall),
                ])),
                footer: const Padding(padding: EdgeInsets.all(20), child: Text('Dáta: Open-Meteo • open-meteo.com', style: TextStyle(fontSize: 11))),
                buildDefaultDragHandles: false,
                itemCount: c.cities.length, onReorder: c.move,
                itemBuilder: (context, i) {
                  final city = c.cities[i];
                  // ID mesta je stabilný kľúč pri presune aj mazaní. Potiahnutie doľava vyvolá odstránenie.
                  return Dismissible(key: ValueKey(city.id),
                    direction: c.editing ? DismissDirection.none : DismissDirection.endToStart,
                    resizeDuration: null,
                    confirmDismiss: (_) async => !c.editing,
                    onDismissed: (_) => c.remove(city),
                    background: Container(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      padding: const EdgeInsets.only(right: 24), alignment: Alignment.centerRight,
                      decoration: BoxDecoration(color: Theme.of(context).colorScheme.errorContainer, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.onErrorContainer)),
                    child: WeatherTile(city: city, data: c.weather[city.id], error: c.errors[city.id] ?? (c.noNetwork ? 'Bez pripojenia' : null),
                      index: i, editing: c.editing, fahrenheit: c.settings.fahrenheit,
                      onDelete: () => c.remove(city),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailPage(city: city, controller: c)))),
                  );
                },
              ))),
          ])),
      );
    });
}

// Pomocný widget pre upozornenia a voliteľné tlačidlo opakovania požiadavky.
class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.onRetry});
  final String text;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: colors.errorContainer, child: Row(children: [
        Icon(Icons.info_outline, color: colors.onErrorContainer), const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: colors.onErrorContainer))),
        if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Obnoviť')),
      ]));
  }
}
