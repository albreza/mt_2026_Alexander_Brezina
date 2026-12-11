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
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/alert_service.dart';
import 'weather_controller.dart';
import 'widgets/shake_refresh_scope.dart';

// Kontrola, či zariadenie hlási aspoň jeden typ sieťového pripojenia.
bool _hasConnection(List<ConnectivityResult> results) =>
    results.any((r) => r != ConnectivityResult.none);

// Stream poskytne úvodný stav a následne udalosti o zmenách pripojenia.
Stream<bool> _connectionChanges(Connectivity connectivity) async* {
  try { yield _hasConnection(await connectivity.checkConnectivity()); }
  catch (_) { /* Pokračujeme v sledovaní zmien, aj keď prvá kontrola zlyhá. */ }
  yield* connectivity.onConnectivityChanged.map(_hasConnection);
}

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
    final connectivity = Connectivity();
    final notifier = NotificationService();
    // Chyba inicializácie notifikácií nesmie znefunkčniť pôvodné počasie.
    try {
      await notifier.init();
    } catch (e) {
      debugPrint('Inicializácia upozornení zlyhala: $e');
    }
    final alerts = AlertService(notifier: notifier,
      readLastDay: store.lastAlertDay, writeLastDay: store.saveAlertDay);
    // Závislosti vytvárame na jednom mieste a odovzdávame cez konštruktor.
    runApp(WeatherApp(controller: WeatherController(repository: SqliteCityRepository(db), api: WeatherApi(),
      settingsStore: store, settings: settings, cache: SqliteWeatherCache(db), history: SqliteTemperatureHistory(db),
      alerts: alerts,
      onlineChanges: _connectionChanges(connectivity),
      checkOnline: () async => _hasConnection(await connectivity.checkConnectivity()))));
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

class _WeatherAppState extends State<WeatherApp> with WidgetsBindingObserver {
  // Jedna inštancia služby zachová stav povolenia pri prekresľovaní rozhrania.
  final _location = GeolocatorLocationService();
  @override
  // Pri vytvorení widgetu spustíme načítanie údajov iba raz.
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.controller.start());
  }
  @override
  // Pri návrate aplikácie do popredia znovu skontrolujeme pripojenie.
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(widget.controller.resume());
  }
  @override
  // Pri zániku widgetu uvoľníme zdroje, ktoré používa.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }
  @override
  // Pri zmene stavu controllera sa aktualizuje aj téma aplikácie.
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.controller,
    builder: (context, _) => MaterialApp(
    title: 'Počasie', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C))),
    darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C), brightness: Brightness.dark)),
    themeMode: widget.controller.settings.dark ? ThemeMode.dark : ThemeMode.light,
    home: ShakeRefreshScope(controller: widget.controller,
      child: CitiesPage(controller: widget.controller, location: _location)),
  ));
}
