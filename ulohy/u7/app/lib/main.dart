import 'dart:async';
import 'package:flutter/material.dart';
import 'pages/cities_page.dart';
import 'repositories/city_repository.dart';
import 'services/weather_api.dart';
import 'services/settings_store.dart';
import 'weather_controller.dart';

// Vstupný bod: pripraví služby a načíta potrebné lokálne údaje pred spustením rozhrania.
Future<void> main() async {
  // Inicializácia Flutteru pred použitím natívnych pluginov.
  WidgetsFlutterBinding.ensureInitialized();
  final store = SettingsStore();
  // Nastavenia načítame ešte pred zobrazením prvej obrazovky.
  final settings = await store.load();
  // Závislosti vytvárame na jednom mieste a odovzdávame cez konštruktor.
  runApp(WeatherApp(controller: WeatherController(repository: InMemoryCityRepository(), api: WeatherApi(),
    settingsStore: store, settings: settings)));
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
