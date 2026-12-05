import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'repositories/weather_cache.dart';
import 'repositories/temperature_history.dart';
import 'pages/cities_page.dart';
import 'database/app_database.dart';
import 'repositories/sqlite_city_repository.dart';
import 'services/weather_api.dart';
import 'services/settings_store.dart';
import 'weather_controller.dart';

// Vstupný bod: pripraví služby a načíta potrebné lokálne údaje pred spustením rozhrania.
Future<void> main() async {
  // Inicializácia Flutteru pred použitím natívnych pluginov.
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = SettingsStore();
    // Nastavenia načítame ešte pred zobrazením prvej obrazovky.
    final settings = await store.load();
    // Databázu otvoríme raz a jej inštanciu odovzdáme repozitárom.
    final db = await openAppDatabase();
    // Závislosti vytvárame na jednom mieste a odovzdávame cez konštruktor.
    runApp(WeatherApp(controller: WeatherController(repository: SqliteCityRepository(db), api: WeatherApi(),
      settingsStore: store, settings: settings, cache: SqliteWeatherCache(db), history: SqliteTemperatureHistory(db),
      onlineChanges: Connectivity().onConnectivityChanged.map((results) =>
        results.any((r) => r != ConnectivityResult.none)))));
  } catch (e) {
    debugPrint('Startup error: $e');
    runApp(MaterialApp(home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Aplikáciu sa nepodarilo inicializovať.'),
        TextButton(onPressed: () => unawaited(main()), child: const Text('Skúsiť znova')),
      ]))))));
  }
}

// Koreňový widget určuje základný vzhľad a domovskú obrazovku aplikácie.
class WeatherApp extends StatefulWidget {
  const WeatherApp({super.key, required this.controller});
  final WeatherController controller;
  @override
  State<WeatherApp> createState() => _WeatherAppState();
}

class _WeatherAppState extends State<WeatherApp> {
  @override
  // Pri vytvorení widgetu spustíme načítanie údajov iba raz.
  void initState() { super.initState(); unawaited(widget.controller.start()); }
  @override
  // Pri zániku widgetu uvoľníme zdroje, ktoré používa.
  void dispose() { widget.controller.dispose(); super.dispose(); }
  @override
  // Pri zmene stavu controllera sa aktualizuje aj téma aplikácie.
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.controller,
    builder: (context, _) => MaterialApp(
    title: 'Počasie', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C))),
    darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C), brightness: Brightness.dark)),
    themeMode: widget.controller.settings.dark ? ThemeMode.dark : ThemeMode.light,
    home: CitiesPage(controller: widget.controller),
  ));
}
