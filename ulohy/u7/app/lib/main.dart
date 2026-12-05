import 'dart:async';
import 'package:flutter/material.dart';
import 'pages/cities_page.dart';
import 'repositories/city_repository.dart';
import 'services/weather_api.dart';
import 'weather_controller.dart';

// Vstupný bod: vytvorí API a repozitár v pamäti a odovzdá ich controlleru.
void main() {
  // Inicializácia Flutteru pred použitím natívnych pluginov.
  WidgetsFlutterBinding.ensureInitialized();
  // Závislosti vytvárame na jednom mieste a odovzdávame cez konštruktor.
  runApp(WeatherApp(controller: WeatherController(repository: InMemoryCityRepository(), api: WeatherApi())));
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
  Widget build(BuildContext context) => MaterialApp(
    title: 'Počasie', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C))),
    home: CitiesPage(controller: widget.controller),
  );
}
